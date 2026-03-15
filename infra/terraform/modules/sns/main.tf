# ──────────────────────────────────────────────
# SNS Module
# ──────────────────────────────────────────────
# FR-022 — task-completed topic
# FR-023 — task-failed topic
# ──────────────────────────────────────────────

variable "name_prefix" {
  type = string
}

variable "tags" {
  type = map(string)
}

resource "aws_sns_topic" "task_completed" {
  name = "${var.name_prefix}-task-completed"
  tags = var.tags
}

resource "aws_sns_topic" "task_failed" {
  name = "${var.name_prefix}-task-failed"
  tags = var.tags
}

# ──────────────────────────────────────────────
# Outputs
# ──────────────────────────────────────────────

output "task_completed_topic_arn" {
  value = aws_sns_topic.task_completed.arn
}

output "task_failed_topic_arn" {
  value = aws_sns_topic.task_failed.arn
}

output "task_completed_topic_name" {
  value = aws_sns_topic.task_completed.name
}

output "task_failed_topic_name" {
  value = aws_sns_topic.task_failed.name
}
