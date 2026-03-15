# ──────────────────────────────────────────────
# SQS Module
# ──────────────────────────────────────────────
# SRS §7.4 — task-queue + task-dlq
# NFR-006 — DLQ for failed messages
# ──────────────────────────────────────────────

variable "name_prefix" {
  type = string
}

variable "visibility_timeout" {
  type    = number
  default = 300
}

variable "max_receive_count" {
  type    = number
  default = 3
}

variable "tags" {
  type = map(string)
}

# ──────────────────────────────────────────────
# Dead Letter Queue
# ──────────────────────────────────────────────

resource "aws_sqs_queue" "task_dlq" {
  name                       = "${var.name_prefix}-task-dlq"
  message_retention_seconds  = 1209600 # 14 days
  tags                       = var.tags
}

# ──────────────────────────────────────────────
# Task Queue
# ──────────────────────────────────────────────

resource "aws_sqs_queue" "task_queue" {
  name                       = "${var.name_prefix}-task-queue"
  visibility_timeout_seconds = var.visibility_timeout
  message_retention_seconds  = 345600 # 4 days

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.task_dlq.arn
    maxReceiveCount     = var.max_receive_count
  })

  tags = var.tags
}

# ──────────────────────────────────────────────
# Outputs
# ──────────────────────────────────────────────

output "task_queue_url" {
  value = aws_sqs_queue.task_queue.url
}

output "task_queue_arn" {
  value = aws_sqs_queue.task_queue.arn
}

output "task_queue_name" {
  value = aws_sqs_queue.task_queue.name
}

output "task_dlq_url" {
  value = aws_sqs_queue.task_dlq.url
}

output "task_dlq_arn" {
  value = aws_sqs_queue.task_dlq.arn
}

output "task_dlq_name" {
  value = aws_sqs_queue.task_dlq.name
}
