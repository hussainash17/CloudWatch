# ──────────────────────────────────────────────
# Lambda Module
# ──────────────────────────────────────────────
# SRS §6.2 — All Lambda function definitions
# 3 API Lambdas + 6 Pipeline Lambdas
# ──────────────────────────────────────────────

variable "name_prefix" {
  type = string
}

variable "runtime" {
  type    = string
  default = "python3.11"
}

variable "timeout" {
  type    = number
  default = 30
}

variable "memory_size" {
  type    = number
  default = 256
}

variable "lambda_task_role_arn" {
  type = string
}

variable "lambda_worker_role_arn" {
  type = string
}

variable "s3_artifacts_bucket" {
  type = string
}

variable "environment_variables" {
  type = map(string)
}

variable "tags" {
  type = map(string)
}

# ──────────────────────────────────────────────
# Lambda Function Definitions
# ──────────────────────────────────────────────

locals {
  api_functions = {
    create_task = {
      handler = "handler.handler"
      role    = var.lambda_task_role_arn
    }
    get_task_status = {
      handler = "handler.handler"
      role    = var.lambda_task_role_arn
    }
    generate_presigned_url = {
      handler = "handler.handler"
      role    = var.lambda_task_role_arn
    }
  }

  pipeline_functions = {
    validate_task = {
      handler = "handler.handler"
      role    = var.lambda_worker_role_arn
    }
    download_file = {
      handler = "handler.handler"
      role    = var.lambda_worker_role_arn
    }
    process_task = {
      handler = "handler.handler"
      role    = var.lambda_worker_role_arn
      timeout = 300 # Processing may take longer
    }
    store_result = {
      handler = "handler.handler"
      role    = var.lambda_worker_role_arn
    }
    update_status = {
      handler = "handler.handler"
      role    = var.lambda_worker_role_arn
    }
    notify_user = {
      handler = "handler.handler"
      role    = var.lambda_worker_role_arn
    }
  }

  all_functions = merge(local.api_functions, local.pipeline_functions)
}

resource "aws_lambda_function" "functions" {
  for_each = local.all_functions

  function_name = "${var.name_prefix}-${each.key}"
  role          = each.value.role
  handler       = each.value.handler
  runtime       = var.runtime
  timeout       = lookup(each.value, "timeout", var.timeout)
  memory_size   = var.memory_size

  s3_bucket = var.s3_artifacts_bucket
  s3_key    = "${each.key}.zip"

  environment {
    variables = var.environment_variables
  }

  tags = var.tags
}

# ──────────────────────────────────────────────
# Outputs
# ──────────────────────────────────────────────

# API Lambda ARNs
output "create_task_arn" {
  value = aws_lambda_function.functions["create_task"].arn
}

output "create_task_invoke_arn" {
  value = aws_lambda_function.functions["create_task"].invoke_arn
}

output "get_task_status_arn" {
  value = aws_lambda_function.functions["get_task_status"].arn
}

output "get_task_status_invoke_arn" {
  value = aws_lambda_function.functions["get_task_status"].invoke_arn
}

output "generate_presigned_url_arn" {
  value = aws_lambda_function.functions["generate_presigned_url"].arn
}

output "generate_presigned_url_invoke_arn" {
  value = aws_lambda_function.functions["generate_presigned_url"].invoke_arn
}

# Pipeline Lambda ARNs
output "validate_task_arn" {
  value = aws_lambda_function.functions["validate_task"].arn
}

output "download_file_arn" {
  value = aws_lambda_function.functions["download_file"].arn
}

output "process_task_arn" {
  value = aws_lambda_function.functions["process_task"].arn
}

output "store_result_arn" {
  value = aws_lambda_function.functions["store_result"].arn
}

output "update_status_arn" {
  value = aws_lambda_function.functions["update_status"].arn
}

output "notify_user_arn" {
  value = aws_lambda_function.functions["notify_user"].arn
}

# All function names (for CloudWatch)
output "function_names" {
  value = [for k, v in aws_lambda_function.functions : v.function_name]
}
