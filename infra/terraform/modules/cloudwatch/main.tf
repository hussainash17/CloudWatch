# ──────────────────────────────────────────────
# CloudWatch Module
# ──────────────────────────────────────────────
# NFR-009 — Structured JSON logs per Lambda
# NFR-010 — Custom metrics
# NFR-011 — Step Functions execution logs
# SRS §11.2 — DLQ alarm
# ──────────────────────────────────────────────

variable "name_prefix" {
  type = string
}

variable "lambda_function_names" {
  type        = list(string)
  description = "List of Lambda function names for log group creation"
}

variable "sqs_dlq_name" {
  type        = string
  description = "SQS DLQ name for alarm monitoring"
}

variable "tags" {
  type = map(string)
}

# ──────────────────────────────────────────────
# Log Groups (one per Lambda)
# ──────────────────────────────────────────────

resource "aws_cloudwatch_log_group" "lambda_logs" {
  for_each = toset(var.lambda_function_names)

  name              = "/aws/lambda/${each.value}"
  retention_in_days = 14
  tags              = var.tags
}

# ──────────────────────────────────────────────
# DLQ Alarm (SRS §11.2)
# ──────────────────────────────────────────────

resource "aws_cloudwatch_metric_alarm" "dlq_messages" {
  alarm_name          = "${var.name_prefix}-dlq-messages"
  alarm_description   = "Alert when task-dlq has messages (failed tasks awaiting review)"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "ApproximateNumberOfMessagesVisible"
  namespace           = "AWS/SQS"
  period              = 60
  statistic           = "Sum"
  threshold           = 0

  dimensions = {
    QueueName = var.sqs_dlq_name
  }

  tags = var.tags
}

# ──────────────────────────────────────────────
# Custom Metric Dashboard (NFR-010)
# ──────────────────────────────────────────────

resource "aws_cloudwatch_dashboard" "main" {
  dashboard_name = "${var.name_prefix}-dashboard"

  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6
        properties = {
          title   = "Task Metrics"
          metrics = [
            ["CloudTasker", "tasks_created", { stat = "Sum", period = 300 }],
            ["CloudTasker", "tasks_completed", { stat = "Sum", period = 300 }],
            ["CloudTasker", "tasks_failed", { stat = "Sum", period = 300 }],
          ]
          view   = "timeSeries"
          region = "us-east-1"
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 0
        width  = 12
        height = 6
        properties = {
          title   = "Queue Depth"
          metrics = [
            ["AWS/SQS", "ApproximateNumberOfMessagesVisible", "QueueName", var.sqs_dlq_name, { stat = "Average", period = 60 }],
          ]
          view   = "timeSeries"
          region = "us-east-1"
        }
      }
    ]
  })
}
