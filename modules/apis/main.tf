locals {
  public_integrations = {
    for key, integration in var.lambda_integrations :
    key => integration if integration.service_tier == "public"
  }

  private_integrations = {
    for key, integration in var.lambda_integrations :
    key => merge(integration, {
      http_method = split(" ", integration.api_integration.route_key)[0]
      path_part   = trimsuffix(trimprefix(split(" ", integration.api_integration.route_key)[1], "/"), "/")
    }) if contains(["private", "isolated"], integration.service_tier)
  }
}

resource "aws_cloudwatch_log_group" "public_api" {
  name              = "/aws/apigateway/${var.name_prefix}-public"
  retention_in_days = 30
}

resource "aws_cloudwatch_log_group" "private_api" {
  name              = "/aws/apigateway/${var.name_prefix}-private"
  retention_in_days = 30
}

resource "aws_apigatewayv2_api" "public" {
  name          = "${var.name_prefix}-public"
  protocol_type = "HTTP"
}

resource "aws_apigatewayv2_integration" "public_lambda" {
  for_each = local.public_integrations

  api_id                 = aws_apigatewayv2_api.public.id
  integration_type       = "AWS_PROXY"
  integration_uri        = each.value.invoke_arn
  integration_method     = "POST"
  payload_format_version = "2.0"
  timeout_milliseconds   = 15000
}

resource "aws_apigatewayv2_route" "public_route" {
  for_each = local.public_integrations

  api_id             = aws_apigatewayv2_api.public.id
  route_key          = each.value.api_integration.route_key
  authorization_type = each.value.api_integration.authorization == "NONE" ? "NONE" : "AWS_IAM"
  target             = "integrations/${aws_apigatewayv2_integration.public_lambda[each.key].id}"
}

resource "aws_apigatewayv2_stage" "public" {
  api_id      = aws_apigatewayv2_api.public.id
  name        = var.public_api_stage_name
  auto_deploy = true

  access_log_settings {
    destination_arn = aws_cloudwatch_log_group.public_api.arn
    format = jsonencode({
      requestId      = "$context.requestId"
      ip             = "$context.identity.sourceIp"
      requestTime    = "$context.requestTime"
      routeKey       = "$context.routeKey"
      status         = "$context.status"
      responseLength = "$context.responseLength"
    })
  }

  default_route_settings {
    throttling_burst_limit = 50
    throttling_rate_limit  = 100
  }

}

resource "aws_lambda_permission" "public_api" {
  for_each = local.public_integrations

  statement_id  = "AllowExecutionFromPublicApiGateway-${each.key}"
  action        = "lambda:InvokeFunction"
  function_name = each.value.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.public.execution_arn}/*/*"
}

resource "aws_api_gateway_rest_api" "private" {
  name = "${var.name_prefix}-private"

  endpoint_configuration {
    types            = ["PRIVATE"]
    vpc_endpoint_ids = [var.execute_api_vpce_id]
  }

}

data "aws_iam_policy_document" "private_api_policy" {
  statement {
    sid    = "AllowInvokeFromExpectedVpce"
    effect = "Allow"

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    actions = ["execute-api:Invoke"]

    resources = [
      "${aws_api_gateway_rest_api.private.execution_arn}/*/*",
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:SourceVpce"
      values   = [var.execute_api_vpce_id]
    }
  }

  statement {
    sid    = "DenyInvokeOutsideExpectedVpce"
    effect = "Deny"

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    actions = ["execute-api:Invoke"]

    resources = [
      "${aws_api_gateway_rest_api.private.execution_arn}/*/*",
    ]

    condition {
      test     = "StringNotEquals"
      variable = "aws:SourceVpce"
      values   = [var.execute_api_vpce_id]
    }
  }
}

resource "aws_api_gateway_rest_api_policy" "private" {
  rest_api_id = aws_api_gateway_rest_api.private.id
  policy      = data.aws_iam_policy_document.private_api_policy.json
}

resource "aws_api_gateway_resource" "private_resource" {
  for_each = local.private_integrations

  rest_api_id = aws_api_gateway_rest_api.private.id
  parent_id   = aws_api_gateway_rest_api.private.root_resource_id
  path_part   = each.value.path_part
}

resource "aws_api_gateway_method" "private_method" {
  for_each = local.private_integrations

  rest_api_id   = aws_api_gateway_rest_api.private.id
  resource_id   = aws_api_gateway_resource.private_resource[each.key].id
  http_method   = each.value.http_method
  authorization = each.value.api_integration.authorization
}

resource "aws_api_gateway_integration" "private_lambda" {
  for_each = local.private_integrations

  rest_api_id             = aws_api_gateway_rest_api.private.id
  resource_id             = aws_api_gateway_resource.private_resource[each.key].id
  http_method             = aws_api_gateway_method.private_method[each.key].http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = each.value.invoke_arn
}

resource "aws_lambda_permission" "private_api" {
  for_each = local.private_integrations

  statement_id  = "AllowExecutionFromPrivateApiGateway-${each.key}"
  action        = "lambda:InvokeFunction"
  function_name = each.value.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.private.execution_arn}/*/${aws_api_gateway_method.private_method[each.key].http_method}${aws_api_gateway_resource.private_resource[each.key].path}"
}

resource "aws_api_gateway_deployment" "private" {
  rest_api_id = aws_api_gateway_rest_api.private.id

  triggers = {
    redeployment = sha1(jsonencode([
      aws_api_gateway_rest_api.private.id,
      aws_api_gateway_rest_api_policy.private.id,
      [for resource in values(aws_api_gateway_resource.private_resource) : resource.id],
      [for method in values(aws_api_gateway_method.private_method) : method.id],
      [for integration in values(aws_api_gateway_integration.private_lambda) : integration.id],
    ]))
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_api_gateway_stage" "private" {
  rest_api_id   = aws_api_gateway_rest_api.private.id
  deployment_id = aws_api_gateway_deployment.private.id
  stage_name    = var.private_api_stage_name

  access_log_settings {
    destination_arn = aws_cloudwatch_log_group.private_api.arn
    format = jsonencode({
      requestId   = "$context.requestId"
      requestTime = "$context.requestTime"
      httpMethod  = "$context.httpMethod"
      resource    = "$context.resourcePath"
      status      = "$context.status"
    })
  }

}
