---
name: Terraform Infrastructure
description: Conventions for managing CloudTasker infrastructure with Terraform
---

# Terraform Infrastructure

## Overview
All CloudTasker infrastructure is managed via **Terraform** (IaC). Manual resource creation is **prohibited** (SRS §7.1). The infrastructure is modularized by AWS service type.

## Directory Structure

```
infra/terraform/
├── main.tf              # Root module composing all sub-modules
├── variables.tf         # Global variables
├── outputs.tf           # Exported ARNs, endpoints, URLs
├── providers.tf         # AWS provider (LocalStack / production)
├── backend.tf           # S3 remote state + DynamoDB lock
├── modules/
│   ├── vpc/             # VPC, subnets, security groups
│   ├── iam/             # IAM roles and policies (4 roles)
│   ├── s3/              # S3 buckets (uploads, results, logs, artifacts)
│   ├── dynamodb/        # DynamoDB tasks table + GSI
│   ├── sqs/             # SQS task-queue + task-dlq
│   ├── sns/             # SNS topics (task-completed, task-failed)
│   ├── lambda/          # Lambda function definitions
│   ├── api_gateway/     # REST API + routes
│   ├── step_functions/  # State machine definition
│   └── cloudwatch/      # Log groups, metrics, alarms
└── environments/
    ├── local/           # terraform.tfvars for LocalStack
    └── prod/            # terraform.tfvars for production
```

## Module Convention

Every module follows this structure:

```
modules/<service>/
├── main.tf          # Resource definitions
├── variables.tf     # Input variables
└── outputs.tf       # Output values
```

### Module Template

```hcl
# variables.tf
variable "environment" {
  type        = string
  description = "Deployment environment (local, prod)"
}

variable "project_name" {
  type        = string
  default     = "cloudtasker"
}

# main.tf
resource "aws_<service>_<resource>" "this" {
  name = "${var.project_name}-${var.environment}-<name>"
  tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}

# outputs.tf
output "<resource>_arn" {
  value = aws_<service>_<resource>.this.arn
}
```

## IAM Roles (Least Privilege — NFR-014)

| Role | Trusted Principal | Permitted Actions |
|------|-------------------|-------------------|
| `lambda-task-role` | `lambda.amazonaws.com` | dynamodb:PutItem, dynamodb:GetItem, sqs:SendMessage, logs:* |
| `lambda-worker-role` | `lambda.amazonaws.com` | s3:GetObject(uploads), s3:PutObject(results), dynamodb:UpdateItem, sns:Publish, logs:* |
| `step-function-role` | `states.amazonaws.com` | lambda:InvokeFunction (pipeline ARNs only) |
| `api-gateway-role` | `apigateway.amazonaws.com` | lambda:InvokeFunction (API ARNs only) |

> **CRITICAL**: No role SHALL use wildcard (`*`) resource permissions without documented justification (NFR-014).

## Terraform Workflow

```bash
# 1. Initialize (download providers, configure backend)
terraform init

# 2. Plan (review changes)
terraform plan -var-file=environments/local/terraform.tfvars

# 3. Apply (provision resources)
terraform apply -var-file=environments/local/terraform.tfvars

# 4. Validate (syntax + semantic check)
terraform validate
```

## Adding a New Resource

1. Determine which module it belongs to (or create a new module)
2. Add resource in `modules/<service>/main.tf`
3. Add input variables in `modules/<service>/variables.tf`
4. Expose outputs in `modules/<service>/outputs.tf`
5. Wire the module in root `main.tf`
6. Run `terraform plan` to verify
7. Run `terraform apply` to deploy

## State Management

- **Remote backend**: S3 bucket for state file + DynamoDB table for locking
- **Local dev**: Can use local backend for simplicity
- **Never edit state manually** — use `terraform state` commands

## Key Rules

- All resources MUST have consistent naming: `cloudtasker-{env}-{resource}`
- All resources MUST have `Project`, `Environment`, `ManagedBy` tags
- Security groups MUST restrict traffic to minimum required ports (SRS §7.2)
- S3 buckets MUST block all public access (NFR-015)
