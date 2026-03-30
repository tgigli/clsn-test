lambda_definitions = {
  private_processor = {
    description  = "Handles public requests and orchestrates internal processing."
    service_tier = "public"
    runtime      = "python3.13"
    handler      = "handler.main"
    architecture = "arm64"
    memory_size  = 512
    timeout      = 15

    environment = {
      LOG_LEVEL = "INFO"
    }

    api_integrations = [
      {
        enabled       = true
        route_key     = "POST /process"
        authorization = "NONE"
      }
    ]
  }

  isolated_processor = {
    description  = "Processes sensitive data in the isolated tier."
    service_tier = "isolated"
    runtime      = "python3.13"
    handler      = "handler.main"
    architecture = "arm64"
    memory_size  = 512
    timeout      = 15

    environment = {
      LOG_LEVEL = "INFO"
    }

    api_integrations = [
      {
        enabled       = true
        route_key     = "POST /process"
        authorization = "AWS_IAM"
      }
    ]
  }
}
