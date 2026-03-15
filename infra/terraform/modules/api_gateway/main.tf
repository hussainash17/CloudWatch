# ──────────────────────────────────────────────
# API Gateway Module
# ──────────────────────────────────────────────
# SRS §8 — REST API with POST /tasks, GET /tasks/{id}, POST /upload
# NFR-012 — Request/response logging
# ──────────────────────────────────────────────

variable "name_prefix" {
  type = string
}

variable "create_task_lambda_arn" {
  type = string
}

variable "create_task_invoke_arn" {
  type = string
}

variable "get_task_status_lambda_arn" {
  type = string
}

variable "get_task_status_invoke_arn" {
  type = string
}

variable "generate_presigned_url_lambda_arn" {
  type = string
}

variable "generate_presigned_url_invoke_arn" {
  type = string
}

variable "tags" {
  type = map(string)
}

# ──────────────────────────────────────────────
# REST API
# ──────────────────────────────────────────────

resource "aws_api_gateway_rest_api" "api" {
  name        = "${var.name_prefix}-api"
  description = "CloudTasker REST API"
  tags        = var.tags
}

# ──────────────────────────────────────────────
# /tasks Resource
# ──────────────────────────────────────────────

resource "aws_api_gateway_resource" "tasks" {
  rest_api_id = aws_api_gateway_rest_api.api.id
  parent_id   = aws_api_gateway_rest_api.api.root_resource_id
  path_part   = "tasks"
}

# POST /tasks
resource "aws_api_gateway_method" "post_tasks" {
  rest_api_id   = aws_api_gateway_rest_api.api.id
  resource_id   = aws_api_gateway_resource.tasks.id
  http_method   = "POST"
  authorization = "NONE"
}

resource "aws_api_gateway_integration" "post_tasks" {
  rest_api_id             = aws_api_gateway_rest_api.api.id
  resource_id             = aws_api_gateway_resource.tasks.id
  http_method             = aws_api_gateway_method.post_tasks.http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = var.create_task_invoke_arn
}

# ──────────────────────────────────────────────
# /tasks/{task_id} Resource
# ──────────────────────────────────────────────

resource "aws_api_gateway_resource" "task_by_id" {
  rest_api_id = aws_api_gateway_rest_api.api.id
  parent_id   = aws_api_gateway_resource.tasks.id
  path_part   = "{task_id}"
}

# GET /tasks/{task_id}
resource "aws_api_gateway_method" "get_task" {
  rest_api_id   = aws_api_gateway_rest_api.api.id
  resource_id   = aws_api_gateway_resource.task_by_id.id
  http_method   = "GET"
  authorization = "NONE"

  request_parameters = {
    "method.request.path.task_id" = true
  }
}

resource "aws_api_gateway_integration" "get_task" {
  rest_api_id             = aws_api_gateway_rest_api.api.id
  resource_id             = aws_api_gateway_resource.task_by_id.id
  http_method             = aws_api_gateway_method.get_task.http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = var.get_task_status_invoke_arn
}

# ──────────────────────────────────────────────
# /upload Resource
# ──────────────────────────────────────────────

resource "aws_api_gateway_resource" "upload" {
  rest_api_id = aws_api_gateway_rest_api.api.id
  parent_id   = aws_api_gateway_rest_api.api.root_resource_id
  path_part   = "upload"
}

# POST /upload
resource "aws_api_gateway_method" "post_upload" {
  rest_api_id   = aws_api_gateway_rest_api.api.id
  resource_id   = aws_api_gateway_resource.upload.id
  http_method   = "POST"
  authorization = "NONE"
}

resource "aws_api_gateway_integration" "post_upload" {
  rest_api_id             = aws_api_gateway_rest_api.api.id
  resource_id             = aws_api_gateway_resource.upload.id
  http_method             = aws_api_gateway_method.post_upload.http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = var.generate_presigned_url_invoke_arn
}

# ──────────────────────────────────────────────
# Deployment & Stage
# ──────────────────────────────────────────────

resource "aws_api_gateway_deployment" "api" {
  rest_api_id = aws_api_gateway_rest_api.api.id

  depends_on = [
    aws_api_gateway_integration.post_tasks,
    aws_api_gateway_integration.get_task,
    aws_api_gateway_integration.post_upload,
  ]

  triggers = {
    redeployment = sha1(jsonencode([
      aws_api_gateway_resource.tasks.id,
      aws_api_gateway_resource.task_by_id.id,
      aws_api_gateway_resource.upload.id,
      aws_api_gateway_method.post_tasks.id,
      aws_api_gateway_method.get_task.id,
      aws_api_gateway_method.post_upload.id,
      aws_api_gateway_integration.post_tasks.id,
      aws_api_gateway_integration.get_task.id,
      aws_api_gateway_integration.post_upload.id,
    ]))
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_api_gateway_stage" "api" {
  deployment_id = aws_api_gateway_deployment.api.id
  rest_api_id   = aws_api_gateway_rest_api.api.id
  stage_name    = "local"
  tags          = var.tags
}

# ──────────────────────────────────────────────
# Lambda Permissions (API GW → Lambda)
# ──────────────────────────────────────────────

resource "aws_lambda_permission" "create_task" {
  statement_id  = "AllowAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = var.create_task_lambda_arn
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.api.execution_arn}/*/*"
}

resource "aws_lambda_permission" "get_task_status" {
  statement_id  = "AllowAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = var.get_task_status_lambda_arn
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.api.execution_arn}/*/*"
}

resource "aws_lambda_permission" "generate_presigned_url" {
  statement_id  = "AllowAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = var.generate_presigned_url_lambda_arn
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.api.execution_arn}/*/*"
}

# ──────────────────────────────────────────────
# Outputs
# ──────────────────────────────────────────────

output "api_id" {
  value = aws_api_gateway_rest_api.api.id
}

output "api_url" {
  value = aws_api_gateway_stage.api.invoke_url
}

output "api_execution_arn" {
  value = aws_api_gateway_rest_api.api.execution_arn
}
