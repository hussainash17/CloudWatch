---
name: LocalStack Development
description: How to set up and use LocalStack for local AWS development with CloudTasker
---

# LocalStack Development

## Overview
CloudTasker uses LocalStack to emulate AWS services locally. All development and testing happens against LocalStack before deploying to real AWS — ensuring code portability with **zero code changes** between environments.

## Prerequisites
- Docker & Docker Compose installed
- `awslocal` CLI: `pip install awscli-local`
- Terraform v1.5+ with AWS provider

## Starting the Environment

```bash
# Start all services
docker compose up -d

# Verify LocalStack is healthy
curl http://localhost:4566/_localstack/health
```

## Docker Compose Configuration

The `docker-compose.yml` must include these services:

```yaml
services:
  localstack:
    image: localstack/localstack:latest
    ports:
      - "4566:4566"          # Gateway port for all services
      - "4510-4559:4510-4559" # Service port range
    environment:
      - SERVICES=s3,sqs,lambda,apigateway,dynamodb,sns,stepfunctions,cloudwatch,iam
      - DEBUG=1
      - LAMBDA_EXECUTOR=docker-reuse
      - DOCKER_HOST=unix:///var/run/docker.sock
    volumes:
      - "/var/run/docker.sock:/var/run/docker.sock"
      - "./tmp/localstack:/var/lib/localstack"
```

## Emulated AWS Services

| Service | Port | Purpose |
|---------|------|---------|
| S3 | 4566 | File uploads, results, Lambda artifacts |
| SQS | 4566 | Task queue + Dead Letter Queue |
| Lambda | 4566 | Serverless functions |
| API Gateway | 4566 | REST API endpoints |
| DynamoDB | 4566 | Task metadata storage |
| SNS | 4566 | Notifications (completed/failed) |
| Step Functions | 4566 | Pipeline orchestration |
| CloudWatch | 4566 | Logs and metrics |
| IAM | 4566 | Roles and policies |

## Terraform Provider Configuration

```hcl
provider "aws" {
  region                      = "us-east-1"
  access_key                  = "test"
  secret_key                  = "test"
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true

  endpoints {
    s3             = "http://localhost:4566"
    sqs            = "http://localhost:4566"
    lambda         = "http://localhost:4566"
    apigateway     = "http://localhost:4566"
    dynamodb       = "http://localhost:4566"
    sns            = "http://localhost:4566"
    stepfunctions  = "http://localhost:4566"
    cloudwatch     = "http://localhost:4566"
    cloudwatchlogs = "http://localhost:4566"
    iam            = "http://localhost:4566"
    sts            = "http://localhost:4566"
  }
}
```

## Common `awslocal` Commands

```bash
# S3
awslocal s3 ls
awslocal s3 cp file.txt s3://uploads/file.txt

# SQS
awslocal sqs list-queues
awslocal sqs receive-message --queue-url http://localhost:4566/000000000000/task-queue

# DynamoDB
awslocal dynamodb scan --table-name tasks

# Lambda
awslocal lambda list-functions
awslocal lambda invoke --function-name create_task --payload '{}' out.json

# SNS
awslocal sns list-topics

# Step Functions
awslocal stepfunctions list-state-machines
awslocal stepfunctions list-executions --state-machine-arn <arn>

# API Gateway
awslocal apigateway get-rest-apis
```

## Deployment Workflow

```bash
# 1. Start LocalStack
docker compose up -d

# 2. Initialize Terraform
cd infra/terraform && terraform init

# 3. Deploy infrastructure
terraform apply -var-file=environments/local/terraform.tfvars -auto-approve

# 4. Package and upload Lambdas
cd ../../ && bash scripts/build_lambdas.sh
bash scripts/upload_artifacts.sh

# 5. Update Lambda code
cd infra/terraform && terraform apply -var-file=environments/local/terraform.tfvars -auto-approve
```

## Troubleshooting

- **LocalStack not starting**: Ensure Docker daemon is running and port 4566 is available
- **Lambda timeout**: Increase `LAMBDA_EXECUTOR` timeout or check Docker socket mounting
- **S3 access denied**: LocalStack doesn't enforce IAM by default; if enabled, check role configuration
- **Step Functions not triggering**: Verify SQS event source mapping is correctly configured
