terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region                      = var.aws_region
  access_key                  = var.environment == "local" ? "test" : null
  secret_key                  = var.environment == "local" ? "test" : null
  skip_credentials_validation = var.environment == "local" ? true : false
  skip_metadata_api_check     = var.environment == "local" ? true : false
  skip_requesting_account_id  = var.environment == "local" ? true : false

  dynamic "endpoints" {
    for_each = var.environment == "local" ? [1] : []
    content {
      s3             = var.localstack_endpoint
      sqs            = var.localstack_endpoint
      lambda         = var.localstack_endpoint
      apigateway     = var.localstack_endpoint
      dynamodb       = var.localstack_endpoint
      sns            = var.localstack_endpoint
      stepfunctions  = var.localstack_endpoint
      cloudwatch     = var.localstack_endpoint
      cloudwatchlogs = var.localstack_endpoint
      iam            = var.localstack_endpoint
      sts            = var.localstack_endpoint
    }
  }
}
