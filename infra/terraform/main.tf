# ──────────────────────────────────────────────
# CloudTasker — Root Module
# ──────────────────────────────────────────────
# Composes all infrastructure sub-modules.
# See infra/terraform/modules/ for individual module definitions.
# ──────────────────────────────────────────────

locals {
  name_prefix = "${var.project_name}-${var.environment}"
  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}

# ──────────────────────────────────────────────
# S3 Buckets
# ──────────────────────────────────────────────

module "s3" {
  source      = "./modules/s3"
  name_prefix = local.name_prefix
  tags        = local.common_tags
}

# ──────────────────────────────────────────────
# DynamoDB
# ──────────────────────────────────────────────

module "dynamodb" {
  source      = "./modules/dynamodb"
  name_prefix = local.name_prefix
  tags        = local.common_tags
}

# ──────────────────────────────────────────────
# SQS
# ──────────────────────────────────────────────

module "sqs" {
  source                 = "./modules/sqs"
  name_prefix            = local.name_prefix
  visibility_timeout     = var.sqs_visibility_timeout
  max_receive_count      = var.sqs_max_receive_count
  tags                   = local.common_tags
}

# ──────────────────────────────────────────────
# SNS
# ──────────────────────────────────────────────

module "sns" {
  source      = "./modules/sns"
  name_prefix = local.name_prefix
  tags        = local.common_tags
}

# ──────────────────────────────────────────────
# IAM
# ──────────────────────────────────────────────

module "iam" {
  source      = "./modules/iam"
  name_prefix = local.name_prefix

  dynamodb_table_arn       = module.dynamodb.table_arn
  sqs_queue_arn            = module.sqs.task_queue_arn
  s3_uploads_bucket_arn    = module.s3.uploads_bucket_arn
  s3_results_bucket_arn    = module.s3.results_bucket_arn
  s3_artifacts_bucket_arn  = module.s3.artifacts_bucket_arn
  sns_completed_topic_arn  = module.sns.task_completed_topic_arn
  sns_failed_topic_arn     = module.sns.task_failed_topic_arn
  tags                     = local.common_tags
}

# ──────────────────────────────────────────────
# Lambda Functions
# ──────────────────────────────────────────────

module "lambda" {
  source      = "./modules/lambda"
  name_prefix = local.name_prefix

  runtime     = var.lambda_runtime
  timeout     = var.lambda_timeout
  memory_size = var.lambda_memory_size

  lambda_task_role_arn   = module.iam.lambda_task_role_arn
  lambda_worker_role_arn = module.iam.lambda_worker_role_arn
  s3_artifacts_bucket    = module.s3.artifacts_bucket_id
  tags                   = local.common_tags

  environment_variables = {
    ENVIRONMENT              = var.environment
    DYNAMODB_TABLE           = module.dynamodb.table_name
    SQS_QUEUE_URL            = module.sqs.task_queue_url
    S3_UPLOADS_BUCKET        = module.s3.uploads_bucket_id
    S3_RESULTS_BUCKET        = module.s3.results_bucket_id
    SNS_COMPLETED_TOPIC_ARN  = module.sns.task_completed_topic_arn
    SNS_FAILED_TOPIC_ARN     = module.sns.task_failed_topic_arn
    PRESIGNED_URL_EXPIRY     = tostring(var.presigned_url_expiry)
    MAX_FILE_SIZE_MB         = tostring(var.max_file_size_mb)
  }
}

# ──────────────────────────────────────────────
# Step Functions
# ──────────────────────────────────────────────

module "step_functions" {
  source      = "./modules/step_functions"
  name_prefix = local.name_prefix

  step_function_role_arn     = module.iam.step_function_role_arn
  validate_task_lambda_arn   = module.lambda.validate_task_arn
  download_file_lambda_arn   = module.lambda.download_file_arn
  process_task_lambda_arn    = module.lambda.process_task_arn
  store_result_lambda_arn    = module.lambda.store_result_arn
  update_status_lambda_arn   = module.lambda.update_status_arn
  notify_user_lambda_arn     = module.lambda.notify_user_arn
  tags                       = local.common_tags
}

# ──────────────────────────────────────────────
# API Gateway
# ──────────────────────────────────────────────

module "api_gateway" {
  source      = "./modules/api_gateway"
  name_prefix = local.name_prefix

  create_task_lambda_arn           = module.lambda.create_task_arn
  create_task_invoke_arn           = module.lambda.create_task_invoke_arn
  get_task_status_lambda_arn       = module.lambda.get_task_status_arn
  get_task_status_invoke_arn       = module.lambda.get_task_status_invoke_arn
  generate_presigned_url_lambda_arn    = module.lambda.generate_presigned_url_arn
  generate_presigned_url_invoke_arn    = module.lambda.generate_presigned_url_invoke_arn
  tags                             = local.common_tags
}

# ──────────────────────────────────────────────
# CloudWatch
# ──────────────────────────────────────────────

module "cloudwatch" {
  source      = "./modules/cloudwatch"
  name_prefix = local.name_prefix

  lambda_function_names = module.lambda.function_names
  sqs_dlq_name          = module.sqs.task_dlq_name
  tags                  = local.common_tags
}
