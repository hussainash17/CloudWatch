# ──────────────────────────────────────────────
# DynamoDB Module
# ──────────────────────────────────────────────
# SRS §6.3 — Tasks table with status-index GSI
# ──────────────────────────────────────────────

variable "name_prefix" {
  type = string
}

variable "tags" {
  type = map(string)
}

resource "aws_dynamodb_table" "tasks" {
  name         = "${var.name_prefix}-tasks"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "task_id"

  attribute {
    name = "task_id"
    type = "S"
  }

  attribute {
    name = "status"
    type = "S"
  }

  global_secondary_index {
    name            = "status-index"
    hash_key        = "status"
    projection_type = "ALL"
  }

  tags = var.tags
}

# ──────────────────────────────────────────────
# Outputs
# ──────────────────────────────────────────────

output "table_name" {
  value = aws_dynamodb_table.tasks.name
}

output "table_arn" {
  value = aws_dynamodb_table.tasks.arn
}

output "status_index_name" {
  value = "status-index"
}
