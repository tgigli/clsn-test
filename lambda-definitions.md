# lambda-definitions.auto.tfvars

This file is the environment-level declaration of which Lambda functions should exist in the stack.

Each top-level key inside `lambda_definitions` is a logical function id used by Terraform, for example:

- `private_processor`
- `isolated_processor`

## Purpose

The file allows the infrastructure to define:

- which Lambda functions should be provisioned
- in which service tier each function belongs
- which API routes should point to each function
- which extra IAM permissions the function should receive

This lets the infrastructure stay stable while future application deployment workflows replace the placeholder Lambda code with real artifacts.

The placeholder behavior is intentionally not configurable in this file. All functions are created with the same initial placeholder response, and Terraform is configured to ignore code drift so later CI/CD workflows can publish the real artifact without Terraform forcing the placeholder ZIP back on the next apply.

## Supported Parameters

Each Lambda object supports the following fields:

- `description`: human-readable purpose of the function
- `service_tier`: logical service profile of the function
- `runtime`: Lambda runtime, for example `python3.13`
- `handler`: Lambda handler entrypoint
- `architecture`: Lambda architecture, for example `arm64`
- `memory_size`: memory in MB
- `timeout`: timeout in seconds
- `reserved_concurrency`: optional reserved concurrency limit
- `environment`: optional map of environment variables
- `api_integrations`: optional list of API Gateway route integrations for the function
- `policy_statements`: optional extra IAM statements for the Lambda execution role

## service_tier

`service_tier` is a logical profile, not a literal subnet name for all cases.

Valid values:

- `public`: Lambda runs in private subnets and is integrated with the public API
- `private`: Lambda runs in private subnets and is integrated with the private API
- `isolated`: Lambda runs in isolated subnets and is integrated with the private API

This maps the service behavior to the intended architecture from the test:

- customer-facing processing stays off public subnets
- internal/private processing can stay in private subnets
- sensitive processing stays in isolated subnets

## handler

`handler` is the Lambda entrypoint.

It tells AWS:

- which file/module to load
- which function inside that file to execute

Example in Python:

```hcl
handler = "handler.main"
```

That means:

- file: `handler.py`
- function: `main`

## api_integrations

`api_integrations` is a list because one Lambda can serve more than one route.

Each entry supports:

- `enabled`: whether Terraform should connect this Lambda to an API route
- `route_key`: route definition, for example `POST /process`
- `authorization`: route authorization mode

### authorization

Supported modes in the current model:

- `NONE`
- `AWS_IAM`

`NONE` means the route does not require IAM authorization at the API Gateway layer.

`AWS_IAM` means the caller must:

- sign the HTTP request with AWS SigV4
- have `execute-api:Invoke` permission on the target API route

In this architecture, `AWS_IAM` is intended for internal/private API calls, such as one Lambda calling another through the private API Gateway.

## policy_statements

`policy_statements` defines extra IAM permissions for the Lambda execution role.

Each statement supports:

- `sid`: statement identifier
- `actions`: IAM actions allowed
- `resources`: resource ARNs covered by the statement

This is where you grant a function access to things like:

- `execute-api:Invoke`
- `s3:GetObject`
- `s3:PutObject`
- `ssm:GetParameter`

Example:

```hcl
policy_statements = [
  {
    sid = "InvokePrivateApi"
    actions = [
      "execute-api:Invoke"
    ]
    resources = [
      "arn:aws:execute-api:us-east-1:123456789012:api-id/*/*"
    ]
  }
]
```

## Example

```hcl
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
      },
      {
        enabled       = true
        route_key     = "GET /health"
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

    policy_statements = [
      {
        sid = "WriteProcessedData"
        actions = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:ListBucket"
        ]
        resources = [
          "arn:aws:s3:::example-bucket",
          "arn:aws:s3:::example-bucket/*"
        ]
      }
    ]
  }
}
```
