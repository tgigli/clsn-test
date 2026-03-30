data "aws_partition" "current" {}
data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

locals {
  placeholder_source = {
    filename = "handler.py"
    content  = <<-PYTHON
      import json

      def main(event, context):
          return {
              "statusCode": 501,
              "headers": {"Content-Type": "application/json"},
              "body": json.dumps(
                  {
                      "message": "Function placeholder deployed. Implementation not released yet."
                  }
              ),
          }
    PYTHON
  }
}

data "archive_file" "placeholder" {
  for_each    = var.lambda_definitions
  type        = "zip"
  output_path = "${path.root}/.lambda-${each.key}.zip"

  source {
    filename = local.placeholder_source.filename
    content  = local.placeholder_source.content
  }
}

data "aws_iam_policy_document" "assume_role" {
  for_each = var.lambda_definitions

  statement {
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }

    actions = ["sts:AssumeRole"]

    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [data.aws_caller_identity.current.account_id]
    }

    condition {
      test     = "ArnLike"
      variable = "aws:SourceArn"
      values = [
        "arn:${data.aws_partition.current.partition}:lambda:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:function:${var.name_prefix}-${replace(each.key, "_", "-")}"
      ]
    }
  }
}

resource "aws_iam_role" "this" {
  for_each = var.lambda_definitions

  name               = "${var.name_prefix}-${replace(each.key, "_", "-")}"
  assume_role_policy = data.aws_iam_policy_document.assume_role[each.key].json
}

resource "aws_iam_role_policy_attachment" "vpc_access" {
  for_each = var.lambda_definitions

  role       = aws_iam_role.this[each.key].name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/service-role/AWSLambdaVPCAccessExecutionRole"
}

data "aws_iam_policy_document" "inline" {
  for_each = var.lambda_definitions

  dynamic "statement" {
    for_each = try(each.value.policy_statements, [])
    content {
      sid       = statement.value.sid
      effect    = "Allow"
      actions   = statement.value.actions
      resources = statement.value.resources
    }
  }
}

resource "aws_iam_role_policy" "inline" {
  for_each = {
    for key, definition in var.lambda_definitions :
    key => definition if length(try(definition.policy_statements, [])) > 0
  }

  name   = "${var.name_prefix}-${replace(each.key, "_", "-")}-inline"
  role   = aws_iam_role.this[each.key].id
  policy = data.aws_iam_policy_document.inline[each.key].json
}

resource "aws_cloudwatch_log_group" "this" {
  for_each = var.lambda_definitions

  name              = "/aws/lambda/${var.name_prefix}-${replace(each.key, "_", "-")}"
  retention_in_days = 30
}

resource "aws_security_group" "this" {
  for_each = var.lambda_definitions

  name        = "${var.name_prefix}-${replace(each.key, "_", "-")}"
  description = "Security group for Lambda ${each.key}"
  vpc_id      = var.security_group_vpc_id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_lambda_function" "this" {
  for_each = var.lambda_definitions

  function_name    = "${var.name_prefix}-${replace(each.key, "_", "-")}"
  description      = each.value.description
  role             = aws_iam_role.this[each.key].arn
  runtime          = each.value.runtime
  handler          = each.value.handler
  architectures    = [each.value.architecture]
  memory_size      = each.value.memory_size
  timeout          = each.value.timeout
  filename         = data.archive_file.placeholder[each.key].output_path
  source_code_hash = data.archive_file.placeholder[each.key].output_base64sha256

  reserved_concurrent_executions = try(each.value.reserved_concurrency, null)

  vpc_config {
    subnet_ids = each.value.service_tier == "isolated" ? var.isolated_subnet_ids : var.private_subnet_ids

    security_group_ids = [
      aws_security_group.this[each.key].id,
    ]
  }

  environment {
    variables = merge(
      {
        PLACEHOLDER_MODE = "not_implemented"
      },
      try(each.value.environment, {})
    )
  }

  lifecycle {
    ignore_changes = [
      filename,
      source_code_hash,
    ]
  }

  depends_on = [
    aws_cloudwatch_log_group.this,
  ]
}
