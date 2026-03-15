# ──────────────────────────────────────────────
# Root Outputs
# ──────────────────────────────────────────────

output "api_gateway_url" {
  description = "API Gateway base URL"
  value       = module.api_gateway.api_url
}

output "dynamodb_table_name" {
  description = "DynamoDB tasks table name"
  value       = module.dynamodb.table_name
}

output "sqs_queue_url" {
  description = "SQS task queue URL"
  value       = module.sqs.task_queue_url
}

output "s3_uploads_bucket" {
  description = "S3 uploads bucket name"
  value       = module.s3.uploads_bucket_id
}

output "s3_results_bucket" {
  description = "S3 results bucket name"
  value       = module.s3.results_bucket_id
}

output "state_machine_arn" {
  description = "Step Functions state machine ARN"
  value       = module.step_functions.state_machine_arn
}
