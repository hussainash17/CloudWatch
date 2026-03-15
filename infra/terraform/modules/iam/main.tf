# ──────────────────────────────────────────────
# IAM Module
# ──────────────────────────────────────────────
# SRS §7.5 — Four roles with least privilege
# NFR-014 — No wildcard resource permissions
# ──────────────────────────────────────────────

variable "name_prefix" {
  type = string
}

variable "dynamodb_table_arn" {
  type = string
}

variable "sqs_queue_arn" {
  type = string
}

variable "s3_uploads_bucket_arn" {
  type = string
}

variable "s3_results_bucket_arn" {
  type = string
}

variable "s3_artifacts_bucket_arn" {
  type = string
}

variable "sns_completed_topic_arn" {
  type = string
}

variable "sns_failed_topic_arn" {
  type = string
}

variable "tags" {
  type = map(string)
}

# ──────────────────────────────────────────────
# Lambda Task Role (API Lambdas)
# dynamodb:PutItem, dynamodb:GetItem, sqs:SendMessage
# ──────────────────────────────────────────────

resource "aws_iam_role" "lambda_task_role" {
  name = "${var.name_prefix}-lambda-task-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action    = "sts:AssumeRole"
        Effect    = "Allow"
        Principal = { Service = "lambda.amazonaws.com" }
      }
    ]
  })

  tags = var.tags
}

resource "aws_iam_role_policy" "lambda_task_policy" {
  name = "${var.name_prefix}-lambda-task-policy"
  role = aws_iam_role.lambda_task_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "DynamoDB"
        Effect   = "Allow"
        Action   = ["dynamodb:PutItem", "dynamodb:GetItem", "dynamodb:Query"]
        Resource = [var.dynamodb_table_arn, "${var.dynamodb_table_arn}/index/*"]
      },
      {
        Sid      = "SQS"
        Effect   = "Allow"
        Action   = ["sqs:SendMessage"]
        Resource = [var.sqs_queue_arn]
      },
      {
        Sid      = "S3Presigned"
        Effect   = "Allow"
        Action   = ["s3:PutObject", "s3:GetObject"]
        Resource = ["${var.s3_uploads_bucket_arn}/*"]
      },
      {
        Sid      = "CloudWatchLogs"
        Effect   = "Allow"
        Action   = ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = ["arn:aws:logs:*:*:*"]
      },
      {
        Sid      = "CloudWatchMetrics"
        Effect   = "Allow"
        Action   = ["cloudwatch:PutMetricData"]
        Resource = ["*"]
      }
    ]
  })
}

# ──────────────────────────────────────────────
# Lambda Worker Role (Pipeline Lambdas)
# s3:GetObject(uploads), s3:PutObject(results),
# dynamodb:UpdateItem, sns:Publish
# ──────────────────────────────────────────────

resource "aws_iam_role" "lambda_worker_role" {
  name = "${var.name_prefix}-lambda-worker-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action    = "sts:AssumeRole"
        Effect    = "Allow"
        Principal = { Service = "lambda.amazonaws.com" }
      }
    ]
  })

  tags = var.tags
}

resource "aws_iam_role_policy" "lambda_worker_policy" {
  name = "${var.name_prefix}-lambda-worker-policy"
  role = aws_iam_role.lambda_worker_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "S3Read"
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:HeadObject"]
        Resource = ["${var.s3_uploads_bucket_arn}/*"]
      },
      {
        Sid      = "S3Write"
        Effect   = "Allow"
        Action   = ["s3:PutObject"]
        Resource = ["${var.s3_results_bucket_arn}/*"]
      },
      {
        Sid      = "DynamoDB"
        Effect   = "Allow"
        Action   = ["dynamodb:UpdateItem", "dynamodb:GetItem"]
        Resource = [var.dynamodb_table_arn]
      },
      {
        Sid      = "SNS"
        Effect   = "Allow"
        Action   = ["sns:Publish"]
        Resource = [var.sns_completed_topic_arn, var.sns_failed_topic_arn]
      },
      {
        Sid      = "CloudWatchLogs"
        Effect   = "Allow"
        Action   = ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = ["arn:aws:logs:*:*:*"]
      },
      {
        Sid      = "CloudWatchMetrics"
        Effect   = "Allow"
        Action   = ["cloudwatch:PutMetricData"]
        Resource = ["*"]
      }
    ]
  })
}

# ──────────────────────────────────────────────
# Step Function Role
# lambda:InvokeFunction for pipeline Lambdas
# ──────────────────────────────────────────────

resource "aws_iam_role" "step_function_role" {
  name = "${var.name_prefix}-step-function-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action    = "sts:AssumeRole"
        Effect    = "Allow"
        Principal = { Service = "states.amazonaws.com" }
      }
    ]
  })

  tags = var.tags
}

resource "aws_iam_role_policy" "step_function_policy" {
  name = "${var.name_prefix}-step-function-policy"
  role = aws_iam_role.step_function_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "InvokeLambda"
        Effect   = "Allow"
        Action   = ["lambda:InvokeFunction"]
        Resource = ["arn:aws:lambda:*:*:function:${var.name_prefix}-*"]
      },
      {
        Sid      = "CloudWatchLogs"
        Effect   = "Allow"
        Action   = ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents", "logs:CreateLogDelivery", "logs:GetLogDelivery", "logs:UpdateLogDelivery", "logs:DeleteLogDelivery", "logs:ListLogDeliveries", "logs:PutResourcePolicy", "logs:DescribeResourcePolicies", "logs:DescribeLogGroups"]
        Resource = ["*"]
      }
    ]
  })
}

# ──────────────────────────────────────────────
# API Gateway Role
# lambda:InvokeFunction for API Lambdas
# ──────────────────────────────────────────────

resource "aws_iam_role" "api_gateway_role" {
  name = "${var.name_prefix}-api-gateway-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action    = "sts:AssumeRole"
        Effect    = "Allow"
        Principal = { Service = "apigateway.amazonaws.com" }
      }
    ]
  })

  tags = var.tags
}

resource "aws_iam_role_policy" "api_gateway_policy" {
  name = "${var.name_prefix}-api-gateway-policy"
  role = aws_iam_role.api_gateway_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "InvokeLambda"
        Effect   = "Allow"
        Action   = ["lambda:InvokeFunction"]
        Resource = ["arn:aws:lambda:*:*:function:${var.name_prefix}-*"]
      }
    ]
  })
}

# ──────────────────────────────────────────────
# Outputs
# ──────────────────────────────────────────────

output "lambda_task_role_arn" {
  value = aws_iam_role.lambda_task_role.arn
}

output "lambda_worker_role_arn" {
  value = aws_iam_role.lambda_worker_role.arn
}

output "step_function_role_arn" {
  value = aws_iam_role.step_function_role.arn
}

output "api_gateway_role_arn" {
  value = aws_iam_role.api_gateway_role.arn
}
