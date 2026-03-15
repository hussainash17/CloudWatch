---
name: Step Functions Pipeline
description: How to define and manage the CloudTasker Step Functions workflow
---

# Step Functions Pipeline

## Overview
CloudTasker uses **AWS Step Functions** to orchestrate the multi-step task processing pipeline. The workflow is defined in Amazon States Language (ASL) and stored at `state_machine/task_pipeline.asl.json`.

## Pipeline States (FR-014)

The following ordered states MUST be present:

```
ValidateTask → DownloadFile → ProcessTask → StoreResult → UpdateStatus → NotifyUser
```

```mermaid
graph TD
    Start["SQS Message"] --> VT["ValidateTask"]
    VT --> DF["DownloadFile"]
    DF --> PT["ProcessTask"]
    PT --> SR["StoreResult"]
    SR --> US["UpdateStatus"]
    US --> NU["NotifyUser"]
    NU --> End["Success"]
    
    VT -- Catch --> FH["FailureHandler"]
    DF -- Catch --> FH
    PT -- Catch --> FH
    SR -- Catch --> FH
    FH --> NUF["NotifyUser (Failed)"]
    NUF --> EndFail["Fail"]
```

## ASL Definition Pattern

```json
{
  "Comment": "CloudTasker Task Processing Pipeline",
  "StartAt": "ValidateTask",
  "States": {
    "ValidateTask": {
      "Type": "Task",
      "Resource": "${validate_task_lambda_arn}",
      "Retry": [
        {
          "ErrorEquals": ["Lambda.ServiceException", "Lambda.TooManyRequestsException"],
          "IntervalSeconds": 2,
          "MaxAttempts": 2,
          "BackoffRate": 2.0
        }
      ],
      "Catch": [
        {
          "ErrorEquals": ["States.ALL"],
          "Next": "HandleFailure",
          "ResultPath": "$.error"
        }
      ],
      "Next": "DownloadFile"
    }
  }
}
```

## Error Handling (NFR-008, SRS §11.3)

Every Lambda invocation state MUST define:

### Retry Configuration
```json
"Retry": [
  {
    "ErrorEquals": [
      "Lambda.ServiceException",
      "Lambda.AWSLambdaException",
      "Lambda.TooManyRequestsException"
    ],
    "IntervalSeconds": 2,
    "MaxAttempts": 2,
    "BackoffRate": 2.0
  }
]
```

### Catch Configuration
```json
"Catch": [
  {
    "ErrorEquals": ["States.ALL"],
    "Next": "HandleFailure",
    "ResultPath": "$.error"
  }
]
```

### Failure Handler State
The `HandleFailure` state captures error details and transitions to `NotifyUser` with failure status:

```json
"HandleFailure": {
  "Type": "Pass",
  "Parameters": {
    "task_id.$": "$.task_id",
    "status": "failed",
    "error_message.$": "$.error.Cause"
  },
  "Next": "UpdateStatusFailed"
}
```

## SQS → Step Functions Trigger (FR-013)

The SQS consumer triggers a Step Functions execution for each dequeued message. This is implemented via a Lambda that reads from SQS and starts the execution:

```python
def handler(event, context):
    for record in event["Records"]:
        message = json.loads(record["body"])
        sfn_client.start_execution(
            stateMachineArn=STATE_MACHINE_ARN,
            input=json.dumps(message)
        )
```

## Adding a New Pipeline State

1. Create the Lambda function (see `lambda-development` skill)
2. Add the state definition in `state_machine/task_pipeline.asl.json`
3. Include `Retry` and `Catch` blocks
4. Wire the Lambda ARN in the Step Functions Terraform module
5. Add the Lambda ARN to the `step-function-role` invoke permissions
6. Test via: `awslocal stepfunctions start-execution --state-machine-arn <arn> --input '...'`

## Testing Pipeline Executions

```bash
# Start an execution
awslocal stepfunctions start-execution \
  --state-machine-arn arn:aws:states:us-east-1:000000000000:stateMachine:cloudtasker-pipeline \
  --input '{"task_id": "test-123", "task_type": "image_resize", "input_file": "s3://uploads/test.png"}'

# Check execution status
awslocal stepfunctions describe-execution \
  --execution-arn <execution-arn>

# List executions
awslocal stepfunctions list-executions \
  --state-machine-arn <arn>
```
