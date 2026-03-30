# clsn-test

## Overview

This repository contains the proposed Terraform architecture for the senior DevOps technical test. The target is a secure AWS environment with three network tiers:

- `public`: NAT Gateway only
- `private`: Lambda with controlled internet egress through NAT
- `isolated`: Lambda with no internet egress, private API access only, and S3 access through VPC endpoints

The main goal is to demonstrate strong security boundaries, clear Terraform structure, and pragmatic AWS design choices for a system that handles both public API traffic and sensitive internal processing.

## Architecture Summary

Planned request flow:

1. Client calls a public API Gateway endpoint.
2. The public API invokes a Lambda function running in private subnets.
3. The private Lambda calls a private API Gateway endpoint restricted to the VPC.
4. The private API invokes an isolated Lambda function in isolated subnets.
5. The isolated Lambda stores processed sensitive data in an encrypted S3 bucket.
6. The isolated Lambda returns only non-sensitive output to the private Lambda, which responds to the client.

Core AWS components:

- VPC with public, private, and isolated subnets across multiple AZs
- NAT Gateway in public subnet
- Public API Gateway for client traffic
- Private API Gateway for internal-only invocation
- Two Lambda functions with dedicated least-privilege IAM roles
- S3 bucket with SSE-KMS and blocked public access
- VPC endpoints for S3, CloudWatch Logs, STS, and other required services
- AWS WAF associated with the public API entrypoint
- CloudWatch logging, metrics, and basic alarms

## Technical Choices

### Terraform approach

The preference for this implementation is:

1. Use official or AWS-verified Terraform modules where they are mature and appropriate.
2. Use official HashiCorp providers with explicit version constraints.
3. Use native `aws_*` resources directly for security-sensitive components when a solid official module is not available or when direct resource control is clearer.

This is intentional. For VPC, a verified AWS module exists and is a good fit. For Lambda and API Gateway, the most common modules are community modules rather than AWS-verified modules, so the preferred implementation is to manage those components directly with the AWS provider to keep security controls explicit.

### Preferred module and provider versions

Versions verified on **2026-03-30**:

- Terraform provider `hashicorp/aws`: `6.38.0`
- Terraform provider `hashicorp/archive`: `2.7.1`
- Terraform provider `hashicorp/random`: `3.8.1`
- Preferred AWS-verified VPC module: `aws-ia/vpc/aws` `4.7.3`

Additional registry findings used for design decisions:

- Popular Lambda module found: `terraform-aws-modules/lambda/aws` `8.7.0`
- Popular API Gateway v2 module found: `terraform-aws-modules/apigateway-v2/aws` `6.1.0`

These two are widely used, but not AWS-verified. For this exercise, the preferred implementation is:

- VPC: use `aws-ia/vpc/aws`
- Lambda: prefer direct `aws_lambda_*`, `aws_iam_*`, and packaging resources
- API Gateway: prefer direct `aws_apigatewayv2_*` resources for the public API and `aws_api_gateway_rest_api` or private API Gateway resources as needed for strict access control

## Security Design

Key controls intended for the solution:

- Isolated subnets with no route to NAT Gateway or Internet Gateway
- Private API restricted by resource policy and VPC endpoint conditions
- Least-privilege IAM roles for each Lambda
- KMS encryption for S3 objects and logs where applicable
- S3 bucket public access block enabled
- Security groups scoped to required east-west traffic only
- VPC endpoints used instead of public internet access for AWS service communication
- WAF rules on the public API layer
- CloudWatch logs with retention policy and audit visibility

## Suggested Repository Structure

```text
.
├── README.md
├── versions.tf
├── providers.tf
├── backend.tf
├── variables.tf
├── outputs.tf
├── main.tf
├── modules/
│   ├── network/
│   ├── public_api/
│   ├── private_api/
│   ├── lambda_private/
│   ├── lambda_isolated/
│   ├── storage/
│   ├── security/
│   └── observability/
└── envs/
    └── dev/
```

## State Management

Recommended backend:

- S3 backend for Terraform state
- DynamoDB state locking if using the classic lock model, or the current AWS-supported locking approach appropriate to the selected backend strategy
- Separate state per environment
- Remote state encryption enabled

## What Would Be Implemented

If fully implemented, the Terraform code would include:

- Version-pinned providers and module constraints
- Reusable modules with clear inputs and outputs
- Multi-AZ subnet layout
- Route tables separating public, private, and isolated traffic patterns
- Lambda deployment package handling
- Public API integration with the private Lambda
- Private API integration with the isolated Lambda
- S3 bucket policy scoped to the isolated Lambda role and VPC endpoint usage
- WAF Web ACL with baseline managed rules
- Logging and basic operational alarms

## Trade-offs

- Using direct AWS resources for Lambda and API Gateway increases resource count but gives tighter security control and clearer reviewability.
- Using the AWS-verified VPC module reduces boilerplate while still keeping the most critical network topology explicit.
- A fully production-ready implementation would also include CI validation, policy-as-code checks, and automated security testing, but those are outside the scope of this exercise.

## How AI Assisted

AI was used as an engineering assistant for:

- translating and summarizing the test document
- checking current Terraform provider and module versions
- helping structure the repository and README
- validating design trade-offs between official modules and direct provider resources

All final technical choices should still be reviewed manually, especially for network isolation, IAM scope, and private API access controls.

## Improvements With More Time

Given more time, the next steps would be:

- implement the Terraform modules and environment composition
- add `terraform fmt`, `terraform validate`, linting, and security scanning
- add pre-commit hooks and CI workflows
- define CloudWatch alarms and dashboards in more detail
- add KMS key policies and tighter endpoint policies
- add example invocation tests and integration validation
- document operational runbooks and failure modes
