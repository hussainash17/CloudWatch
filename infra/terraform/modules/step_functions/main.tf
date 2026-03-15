# ──────────────────────────────────────────────
# Step Functions Module
# ──────────────────────────────────────────────
# SRS §4.4 — Pipeline orchestration
# FR-014 — ValidateTask → DownloadFile → ProcessTask → StoreResult → UpdateStatus → NotifyUser
# ──────────────────────────────────────────────

variable "name_prefix" {
  type = string
}

variable "step_function_role_arn" {
  type = string
}

variable "validate_task_lambda_arn" {
  type = string
}

variable "download_file_lambda_arn" {
  type = string
}

variable "process_task_lambda_arn" {
  type = string
}

variable "store_result_lambda_arn" {
  type = string
}

variable "update_status_lambda_arn" {
  type = string
}

variable "notify_user_lambda_arn" {
  type = string
}

variable "tags" {
  type = map(string)
}

# ──────────────────────────────────────────────
# State Machine
# ──────────────────────────────────────────────

resource "aws_sfn_state_machine" "pipeline" {
  name     = "${var.name_prefix}-pipeline"
  role_arn = var.step_function_role_arn

  definition = jsonencode({
    Comment = "CloudTasker Task Processing Pipeline"
    StartAt = "ValidateTask"

    States = {
      ValidateTask = {
        Type     = "Task"
        Resource = var.validate_task_lambda_arn
        Retry = [
          {
            ErrorEquals     = ["Lambda.ServiceException", "Lambda.AWSLambdaException", "Lambda.TooManyRequestsException"]
            IntervalSeconds = 2
            MaxAttempts     = 2
            BackoffRate     = 2.0
          }
        ]
        Catch = [
          {
            ErrorEquals = ["States.ALL"]
            Next        = "HandleFailure"
            ResultPath  = "$.error"
          }
        ]
        Next = "DownloadFile"
      }

      DownloadFile = {
        Type     = "Task"
        Resource = var.download_file_lambda_arn
        Retry = [
          {
            ErrorEquals     = ["Lambda.ServiceException", "Lambda.AWSLambdaException", "Lambda.TooManyRequestsException"]
            IntervalSeconds = 2
            MaxAttempts     = 2
            BackoffRate     = 2.0
          }
        ]
        Catch = [
          {
            ErrorEquals = ["States.ALL"]
            Next        = "HandleFailure"
            ResultPath  = "$.error"
          }
        ]
        Next = "ProcessTask"
      }

      ProcessTask = {
        Type     = "Task"
        Resource = var.process_task_lambda_arn
        Retry = [
          {
            ErrorEquals     = ["Lambda.ServiceException", "Lambda.AWSLambdaException", "Lambda.TooManyRequestsException"]
            IntervalSeconds = 2
            MaxAttempts     = 2
            BackoffRate     = 2.0
          }
        ]
        Catch = [
          {
            ErrorEquals = ["States.ALL"]
            Next        = "HandleFailure"
            ResultPath  = "$.error"
          }
        ]
        Next = "StoreResult"
      }

      StoreResult = {
        Type     = "Task"
        Resource = var.store_result_lambda_arn
        Retry = [
          {
            ErrorEquals     = ["Lambda.ServiceException", "Lambda.AWSLambdaException", "Lambda.TooManyRequestsException"]
            IntervalSeconds = 2
            MaxAttempts     = 2
            BackoffRate     = 2.0
          }
        ]
        Catch = [
          {
            ErrorEquals = ["States.ALL"]
            Next        = "HandleFailure"
            ResultPath  = "$.error"
          }
        ]
        Next = "UpdateStatus"
      }

      UpdateStatus = {
        Type     = "Task"
        Resource = var.update_status_lambda_arn
        Parameters = {
          "task_id.$"    = "$.task_id"
          "status"       = "completed"
          "output_file.$" = "$.output_file"
        }
        Retry = [
          {
            ErrorEquals     = ["Lambda.ServiceException", "Lambda.AWSLambdaException", "Lambda.TooManyRequestsException"]
            IntervalSeconds = 2
            MaxAttempts     = 2
            BackoffRate     = 2.0
          }
        ]
        Catch = [
          {
            ErrorEquals = ["States.ALL"]
            Next        = "HandleFailure"
            ResultPath  = "$.error"
          }
        ]
        Next = "NotifyUser"
      }

      NotifyUser = {
        Type     = "Task"
        Resource = var.notify_user_lambda_arn
        Parameters = {
          "task_id.$"    = "$.task_id"
          "status.$"     = "$.status"
          "output_file.$" = "$.output_file"
        }
        Retry = [
          {
            ErrorEquals     = ["Lambda.ServiceException", "Lambda.AWSLambdaException", "Lambda.TooManyRequestsException"]
            IntervalSeconds = 2
            MaxAttempts     = 2
            BackoffRate     = 2.0
          }
        ]
        End = true
      }

      # ── Failure Path ──
      HandleFailure = {
        Type = "Pass"
        Parameters = {
          "task_id.$"      = "$.task_id"
          "status"         = "failed"
          "error_message.$" = "$.error.Cause"
        }
        Next = "UpdateStatusFailed"
      }

      UpdateStatusFailed = {
        Type     = "Task"
        Resource = var.update_status_lambda_arn
        Retry = [
          {
            ErrorEquals     = ["Lambda.ServiceException", "Lambda.AWSLambdaException"]
            IntervalSeconds = 2
            MaxAttempts     = 2
            BackoffRate     = 2.0
          }
        ]
        Next = "NotifyUserFailed"
      }

      NotifyUserFailed = {
        Type     = "Task"
        Resource = var.notify_user_lambda_arn
        Retry = [
          {
            ErrorEquals     = ["Lambda.ServiceException", "Lambda.AWSLambdaException"]
            IntervalSeconds = 2
            MaxAttempts     = 2
            BackoffRate     = 2.0
          }
        ]
        Next = "PipelineFailed"
      }

      PipelineFailed = {
        Type  = "Fail"
        Error = "TaskProcessingFailed"
        Cause = "Task processing pipeline encountered an unrecoverable error"
      }
    }
  })

  tags = var.tags
}

# ──────────────────────────────────────────────
# Outputs
# ──────────────────────────────────────────────

output "state_machine_arn" {
  value = aws_sfn_state_machine.pipeline.arn
}

output "state_machine_name" {
  value = aws_sfn_state_machine.pipeline.name
}
