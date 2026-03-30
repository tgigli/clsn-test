output "lambda_integrations" {
  value = {
    for item in flatten([
      for function_key, definition in var.lambda_definitions : [
        for index, integration in try(definition.api_integrations, []) : {
          key           = "${function_key}-${index}"
          function_key  = function_key
          integration   = integration
          function_arn  = aws_lambda_function.this[function_key].arn
          function_name = aws_lambda_function.this[function_key].function_name
          invoke_arn    = aws_lambda_function.this[function_key].invoke_arn
        } if try(integration.enabled, false)
      ]
    ]) :
    item.key => {
      api_integration = item.integration
      service_tier    = var.lambda_definitions[item.function_key].service_tier
      function_arn    = item.function_arn
      function_name   = item.function_name
      invoke_arn      = item.invoke_arn
    }
  }
}
