# clsn-test

## Overview

This repository contains a Terraform-based solution for the senior DevOps technical test. The scope from the PDF is infrastructure only, so the implementation focuses on secure network segmentation, state management, modular Terraform structure, API exposure controls, and deployment-ready Lambda infrastructure rather than application code.

The target environment is a secure three-tier AWS setup:

- `public`: public subnets used only for NAT Gateway egress
- `private`: private subnets with controlled outbound access through NAT
- `isolated`: isolated subnets with no default route to NAT Gateway or Internet Gateway

## Current Status

The current stack is implemented as local Terraform modules and validated successfully with `terraform validate`.

The current model includes two Lambda functions defined in [lambda-definitions.auto.tfvars](/home/tgigli/ghorg/tgigli/clsn-test/lambda-definitions.auto.tfvars):

- `private_processor`
- `isolated_processor`

These functions are created with initial bootstrap code so the APIs, IAM, VPC placement, logging, and permissions model can exist now, while leaving the real application artifact for a later GitHub Actions deployment workflow. Terraform is configured to ignore Lambda code drift so future application deployments can update function code without Terraform forcing the bootstrap artifact back on the next apply.

## Architecture Summary

Target request flow from the exercise:

1. Client request to the public API Gateway
2. Public API Gateway to a private-tier Lambda
3. Private-tier Lambda to an isolated-tier Lambda through a private API Gateway
4. Isolated-tier Lambda stores processed sensitive data in S3
5. Isolated-tier Lambda returns a non-sensitive result to the private tier
6. Private tier returns a response to the client

Current infrastructure status relative to that flow:

- the public API exists and integrates with the `private_processor` Lambda
- the private API exists and integrates with the `isolated_processor` Lambda
- the network, storage, IAM, logging, and security foundations are in place
- the real business logic is intentionally deferred to a future application deployment step

## Terraform Structure

The repository is organized around local modules:

- `modules/network`
- `modules/storage`
- `modules/lambdas`
- `modules/apis`
- `modules/security`

Root composition is handled through:

- [main.tf](/home/tgigli/ghorg/tgigli/clsn-test/main.tf)
- [variables.tf](/home/tgigli/ghorg/tgigli/clsn-test/variables.tf)
- [locals.tf](/home/tgigli/ghorg/tgigli/clsn-test/locals.tf)
- [outputs.tf](/home/tgigli/ghorg/tgigli/clsn-test/outputs.tf)
- [lambda-definitions.auto.tfvars](/home/tgigli/ghorg/tgigli/clsn-test/lambda-definitions.auto.tfvars)

## Provider and Module Versions

Versions verified on **2026-03-30**:

- Terraform provider `hashicorp/aws`: `6.38.0`
- Terraform provider `hashicorp/archive`: `2.7.1`
- Terraform provider `hashicorp/random`: `3.8.1`
- VPC module in use: `terraform-aws-modules/vpc/aws` `6.6.0`

## Security Controls Implemented

Current controls include:

- isolated subnets with no default internet egress
- NAT Gateway egress for the private tier, with one NAT Gateway per AZ for better resilience
- private API Gateway configured as `PRIVATE`
- private API restricted by `aws:SourceVpce`
- private API method authorization set to `AWS_IAM`
- VPC endpoints for `execute-api`, `logs`, `sts`, and `s3`
- S3 bucket encryption enabled
- S3 public access block enabled
- S3 bucket policy denying insecure transport
- WAF attached to the public API
- CloudWatch access logs for public and private APIs
- IAM roles and VPC access permissions for Lambda functions

## State Management

Terraform remote state is configured through:

- [backend.tf](/home/tgigli/ghorg/tgigli/clsn-test/backend.tf)
- [backend.hcl](/home/tgigli/ghorg/tgigli/clsn-test/backend.hcl)

The backend uses:

- S3 remote state
- encrypted state storage
- AWS CLI profile `tgwe`

## Trade-offs

- Real Lambda business logic is not part of this implementation because the exercise explicitly scopes the work to infrastructure.
- Bootstrap Lambda code is used instead of temporary mock API integrations so the routing, IAM, logging, and API-to-Lambda permissions model can already be validated.
- Lambda code is expected to be updated later by an application deployment workflow, while Terraform keeps ownership of the infrastructure configuration around those functions.
- NAT Gateways are configured per AZ for stronger availability, with the explicit trade-off of higher cost than a single shared NAT Gateway design.
- The public API stage is currently set to `v1`, which is a simple way to expose an initial API version; in a larger platform, stage names could instead represent environments while API versioning moves into the route path.
- The VPC uses a mature community module, while the rest of the architecture remains explicit and modular inside the repository.

## How AI Assisted

AI was used as an engineering assistant for:

- translating and summarizing the test document
- checking current Terraform provider and module versions
- helping structure the repository and module boundaries
- validating trade-offs around NAT, private API controls, Lambda rollout strategy, and encryption hardening

Final design choices still require human review, especially around future Lambda rollout strategy, private API authorization boundaries, and production deployment workflow design.

## Improvements With More Time

Given more time, the next steps would be:

- introduce a GitHub Actions workflow to update Lambda code independently from infrastructure changes
- tighten the private API further with VPC endpoint policies
- expand observability with alarms and dashboards
- add CI validation, linting, and security scanning
- add integration tests for the complete request flow
- document operational runbooks and failure scenarios

Additional hardening note:

- If the public API were intended for a controlled set of corporate or B2B consumers instead of general internet clients, mutual TLS (mTLS) on a custom API Gateway domain would be a strong additional control to authenticate client systems by certificate.
- Depending on company security policy, the S3 bucket could be moved from SSE-S3 to SSE-KMS with a customer-managed KMS key for tighter key governance and audit controls.
- Depending on company security policy, CloudWatch log groups could also be encrypted with a customer-managed KMS key instead of relying on the default service-managed approach.
- As an additional defense-in-depth measure, the isolated-tier Lambda security group egress could be restricted further to only the destinations and ports strictly required for VPC endpoints and approved service access.
- The current WAF configuration is intentionally minimal and based on a standard AWS managed rule group; future hardening could add rate limiting, IP allow/deny controls, geo restrictions, bot protection, and route-specific custom inspection rules.
