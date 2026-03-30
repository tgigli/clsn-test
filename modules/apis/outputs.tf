output "private_api_execution_arn" {
  value = aws_api_gateway_rest_api.private.execution_arn
}

output "private_api_url" {
  value = "https://${aws_api_gateway_rest_api.private.id}.execute-api.${var.aws_region}.amazonaws.com/${var.private_api_stage_name}"
}

output "public_api_stage_arn" {
  value = aws_apigatewayv2_stage.public.arn
}

output "public_api_url" {
  value = aws_apigatewayv2_stage.public.invoke_url
}
