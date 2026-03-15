# ──────────────────────────────────────────────
# Global Variables
# ──────────────────────────────────────────────

variable "environment" {
  type        = string
  description = "Deployment environment (local, prod)"
  default     = "local"
}

variable "aws_region" {
  type        = string
  description = "AWS region"
  default     = "us-east-1"
}

variable "project_name" {
  type        = string
  description = "Project name used for resource naming"
  default     = "cloudtasker"
}

variable "localstack_endpoint" {
  type        = string
  description = "LocalStack gateway endpoint URL"
  default     = "http://localhost:4566"
}

# ──────────────────────────────────────────────
# Lambda Configuration
# ──────────────────────────────────────────────

variable "lambda_runtime" {
  type        = string
  description = "Lambda runtime"
  default     = "python3.11"
}

variable "lambda_timeout" {
  type        = number
  description = "Default Lambda timeout in seconds"
  default     = 30
}

variable "lambda_memory_size" {
  type        = number
  description = "Default Lambda memory in MB"
  default     = 256
}

# ──────────────────────────────────────────────
# SQS Configuration
# ──────────────────────────────────────────────

variable "sqs_visibility_timeout" {
  type        = number
  description = "SQS message visibility timeout in seconds"
  default     = 300
}

variable "sqs_max_receive_count" {
  type        = number
  description = "Max receive count before routing to DLQ"
  default     = 3
}

# ──────────────────────────────────────────────
# Pre-signed URL Configuration
# ──────────────────────────────────────────────

variable "presigned_url_expiry" {
  type        = number
  description = "Pre-signed URL expiry in seconds"
  default     = 3600
}

variable "max_file_size_mb" {
  type        = number
  description = "Maximum file upload size in MB"
  default     = 100
}
