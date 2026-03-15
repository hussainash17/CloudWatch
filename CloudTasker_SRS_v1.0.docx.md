  
**SYSTEM REQUIREMENTS SPECIFICATION**

**CloudTasker**

*Event-Driven Cloud Processing Platform*

| Document Type | System Requirements Specification (SRS) |
| :---- | :---- |
| **Version** | 1.0 |
| **Status** | Draft |
| **Date** | March 15, 2026 |
| **Classification** | Internal / Technical |

# **Document Revision History**

| Version | Date | Description | Author(s) |
| :---- | :---- | :---- | :---- |
| 1.0 | Mar 15, 2026 | Initial release of CloudTasker SRS | Engineering Team |

# **1\. Introduction**

## **1.1 Purpose**

This System Requirements Specification (SRS) defines the functional and non-functional requirements for CloudTasker, an event-driven cloud processing platform. The document is intended for software engineers, cloud architects, DevOps engineers, and technical stakeholders involved in the design, development, and deployment of the system.

## **1.2 Scope**

CloudTasker is a cloud-native backend platform designed to accept, queue, process, and notify users about long-running asynchronous tasks including document processing, image transformation, report generation, and data pipeline operations.

The system is architected to operate on AWS infrastructure and is fully reproducible in local development environments using LocalStack. All infrastructure is managed as code using Terraform.

This specification does not cover frontend user interfaces, real-money billing integration, or production AWS account provisioning unless explicitly stated.

## **1.3 Definitions, Acronyms, and Abbreviations**

| Term / Acronym | Definition |
| :---- | :---- |
| **SRS** | System Requirements Specification |
| **API** | Application Programming Interface |
| **SQS** | Amazon Simple Queue Service |
| **SNS** | Amazon Simple Notification Service |
| **S3** | Amazon Simple Storage Service |
| **DLQ** | Dead Letter Queue — receives messages that fail processing repeatedly |
| **IAM** | AWS Identity and Access Management |
| **IaC** | Infrastructure as Code |
| **ARN** | Amazon Resource Name — a unique AWS resource identifier |
| **Step Functions** | AWS Step Functions — serverless workflow orchestration service |
| **Lambda** | AWS Lambda — serverless function compute service |
| **DynamoDB** | Amazon DynamoDB — fully managed NoSQL key-value database |
| **LocalStack** | A local emulation layer for AWS cloud services |
| **Terraform** | HashiCorp Terraform — an open-source Infrastructure as Code tool |
| **Pre-signed URL** | A temporary, signed URL granting time-limited access to an S3 object |

## **1.4 Document Conventions**

Requirements are written using the key word 'MUST' for mandatory items and 'SHOULD' for recommended items, consistent with RFC 2119\. Each functional requirement is identified by a unique ID (e.g., FR-001).

## **1.5 References**

* AWS Well-Architected Framework — https://aws.amazon.com/architecture/well-architected/

* Terraform Documentation — https://developer.hashicorp.com/terraform/docs

* LocalStack Documentation — https://docs.localstack.cloud

* AWS Lambda Developer Guide — https://docs.aws.amazon.com/lambda/latest/dg/

* AWS Step Functions Developer Guide — https://docs.aws.amazon.com/step-functions/latest/dg/

# **2\. System Overview**

## **2.1 Product Description**

CloudTasker provides a scalable asynchronous task processing platform. Users submit processing jobs via a REST API. Jobs are enqueued and routed through a workflow engine that orchestrates multi-step processing pipelines. Results are stored in object storage and users receive notifications upon task completion or failure.

## **2.2 System Context**

The following diagram describes the high-level position of CloudTasker within its operating environment:

  External Client

       |

       v

  API Gateway  ──────────────\>  Amazon Cognito (future)

       |

       v

  Lambda (CreateTask)

       |

    \+--+--+

    |     |

    v     v

 DynamoDB  SQS Queue

           |

           v

   AWS Step Functions

      (Orchestrator)

           |

   \+--------+--------+

   v        v        v

 Lambda  Lambda   Lambda

 Validate Download Process

           |

           v

      S3 (Results)

           |

           v

      SNS (Notify)

## **2.3 System Constraints**

* The platform MUST run in a local Docker-based environment using LocalStack during development.

* All infrastructure MUST be defined using Terraform with no manual provisioning.

* The system MUST emulate AWS service behavior accurately enough to support migration to real AWS without code changes.

* All Lambda functions MUST be packaged as ZIP archives and deployed via S3.

# **3\. Stakeholders and User Classes**

| Stakeholder | Role | Primary Interests |
| :---- | :---- | :---- |
| **Platform Engineers** | Build and maintain the system infrastructure and codebase | Reliability, maintainability, observability, IaC compliance |
| **DevOps / SREs** | Manage deployment pipelines and production operations | Deployment automation, monitoring, alerting, rollback capability |
| **API Consumers** | Submit tasks and retrieve results via REST API | Low latency, clear error messages, stable API contract |
| **QA Engineers** | Validate system behavior end-to-end | Testability, isolated environments, reproducible test cases |
| **Technical Architects** | Define system boundaries and integration patterns | Scalability, security posture, service coupling, cost model |

# **4\. Functional Requirements**

## **4.1 Task Submission**

Requirement ID: FR-001 through FR-005

| ID | Priority | Requirement |
| :---- | :---- | :---- |
| **FR-001** | MUST | The system MUST expose a POST /tasks REST endpoint to accept new task submissions. |
| **FR-002** | MUST | The system MUST validate the incoming request payload for required fields: task\_type, input\_file, and parameters. |
| **FR-003** | MUST | The system MUST persist task metadata (task\_id, task\_type, input\_file, parameters, created\_at, status) to DynamoDB upon successful submission. |
| **FR-004** | MUST | The system MUST publish the task to the SQS task-queue immediately after persistence. |
| **FR-005** | MUST | The system MUST return a 201 Created response containing the assigned task\_id and initial status of 'pending'. |

## **4.2 Task Status Retrieval**

Requirement ID: FR-006 through FR-009

| ID | Priority | Requirement |
| :---- | :---- | :---- |
| **FR-006** | MUST | The system MUST expose a GET /tasks/{task\_id} REST endpoint to retrieve task status. |
| **FR-007** | MUST | The response MUST include: task\_id, status, result\_url (if applicable), created\_at, and completed\_at (if applicable). |
| **FR-008** | MUST | The system MUST return a 404 Not Found response for unrecognized task\_id values. |
| **FR-009** | MUST | Task status values MUST be one of: pending, processing, completed, or failed. |

## **4.3 File Upload**

Requirement ID: FR-010 through FR-012

| ID | Priority | Requirement |
| :---- | :---- | :---- |
| **FR-010** | MUST | The system MUST provide a mechanism for clients to upload files to the S3 'uploads' bucket. |
| **FR-011** | MUST | File upload access MUST be facilitated via pre-signed S3 URLs with a configurable expiry period. |
| **FR-012** | SHOULD | Pre-signed URL generation SHOULD enforce maximum file size limits at the policy level. |

## **4.4 Task Processing Pipeline**

Requirement ID: FR-013 through FR-021

| ID | Priority | Requirement |
| :---- | :---- | :---- |
| **FR-013** | MUST | The SQS consumer MUST trigger an AWS Step Functions execution for each dequeued task. |
| **FR-014** | MUST | The Step Functions workflow MUST include the following ordered states: ValidateTask, DownloadFile, ProcessTask, StoreResult, UpdateStatus, and NotifyUser. |
| **FR-015** | MUST | The ValidateTask state MUST verify that the referenced S3 input file exists and the task type is supported. |
| **FR-016** | MUST | The DownloadFile state MUST retrieve the file from S3 and make it available to the downstream processing state. |
| **FR-017** | MUST | The ProcessTask state MUST execute logic appropriate to the task\_type specified in the task payload. |
| **FR-018** | MUST | The StoreResult state MUST write output to the S3 'results' bucket and record the output\_file path. |
| **FR-019** | MUST | The UpdateStatus state MUST update the DynamoDB task record with the final status and completed\_at timestamp. |
| **FR-020** | MUST | The NotifyUser state MUST publish a message to the appropriate SNS topic upon pipeline completion or failure. |
| **FR-021** | SHOULD | The pipeline SHOULD capture structured error details in the error\_message DynamoDB attribute upon any state failure. |

## **4.5 Notification System**

Requirement ID: FR-022 through FR-024

| ID | Priority | Requirement |
| :---- | :---- | :---- |
| **FR-022** | MUST | The system MUST publish a notification to the 'task-completed' SNS topic when a task finishes successfully. |
| **FR-023** | MUST | The system MUST publish a notification to the 'task-failed' SNS topic when a task fails unrecoverably. |
| **FR-024** | SHOULD | Notification payloads SHOULD include: task\_id, final status, result\_url (if applicable), and error\_message (if applicable). |

# **5\. Non-Functional Requirements**

## **5.1 Performance and Scalability**

| ID | Metric | Target |
| :---- | :---- | :---- |
| **NFR-001** | Task throughput | MUST sustain at least 1,000 task submissions per minute under normal conditions. |
| **NFR-002** | API response latency (task submission) | MUST be below 500ms at the 95th percentile. |
| **NFR-003** | API response latency (status retrieval) | MUST be below 200ms at the 95th percentile. |
| **NFR-004** | Queue depth | SHOULD not exceed 10,000 messages before worker scaling takes effect. |

## **5.2 Reliability and Fault Tolerance**

| ID | Requirement |
| :---- | :---- |
| **NFR-005** | Lambda functions MUST be configured with a maximum retry count of 2 on invocation failure. |
| **NFR-006** | The SQS task-queue MUST be configured with a Dead Letter Queue (task-dlq) to capture messages that fail processing after the maximum number of receive attempts. |
| **NFR-007** | The system MUST remain operational if any single Lambda function is temporarily unavailable, routing affected tasks to the DLQ for manual review. |
| **NFR-008** | Step Functions workflows MUST define Catch and Retry states for each Lambda invocation to handle transient failures. |

## **5.3 Observability**

| ID | Requirement |
| :---- | :---- |
| **NFR-009** | All Lambda function invocations MUST emit structured JSON logs to Amazon CloudWatch Logs. |
| **NFR-010** | The system MUST emit the following custom metrics to CloudWatch: tasks\_created, tasks\_completed, tasks\_failed, and queue\_depth. |
| **NFR-011** | Step Functions execution history MUST be preserved and queryable via CloudWatch. |
| **NFR-012** | API Gateway MUST log all incoming request and response metadata (method, path, status code, latency). |
| **NFR-013** | The system SHOULD support distributed tracing via AWS X-Ray or equivalent correlation IDs in log entries. |

## **5.4 Security**

| ID | Requirement |
| :---- | :---- |
| **NFR-014** | All IAM roles MUST follow the principle of least privilege; no role SHALL be granted wildcard (\*) resource permissions without documented justification. |
| **NFR-015** | S3 buckets MUST block all public access by default; access MUST be mediated via IAM roles or pre-signed URLs only. |
| **NFR-016** | Lambda execution roles MUST be scoped to the specific AWS actions required by each function (e.g., s3:GetObject, dynamodb:UpdateItem). |
| **NFR-017** | SQS queues MUST enforce IAM-based access control; unauthenticated message publishing MUST be denied. |
| **NFR-018** | All service-to-service communication MUST use AWS-managed encryption in transit (TLS 1.2 minimum). |

# **6\. System Architecture**

## **6.1 Service Inventory**

| Layer | AWS Service | Purpose |
| :---- | :---- | :---- |
| **API Layer** | Amazon API Gateway | Exposes RESTful task submission and retrieval endpoints. |
| **Compute** | AWS Lambda | Runs stateless processing logic for task ingestion and each pipeline stage. |
| **Workflow** | AWS Step Functions | Orchestrates multi-step processing pipelines with error handling and retry logic. |
| **Queuing** | Amazon SQS | Decouples API ingestion from worker processing; buffers tasks under load. |
| **Storage** | Amazon S3 | Persists input files, processed output files, Lambda deployment artifacts, and logs. |
| **Database** | Amazon DynamoDB | Stores task metadata and tracks lifecycle status with low-latency lookups. |
| **Notification** | Amazon SNS | Broadcasts task completion and failure events to downstream subscribers. |
| **Observability** | Amazon CloudWatch | Aggregates logs, metrics, and alarms across all platform services. |
| **Identity** | AWS IAM | Governs authentication and authorization between all AWS services. |

## **6.2 Lambda Functions**

| Function Name | Trigger | Responsibility |
| :---- | :---- | :---- |
| **create\_task** | API Gateway POST /tasks | Validates request, persists metadata to DynamoDB, enqueues to SQS. |
| **get\_task\_status** | API Gateway GET /tasks/{id} | Fetches task record from DynamoDB and returns current status. |
| **validate\_task** | Step Functions (ValidateTask state) | Confirms input file existence in S3 and verifies task\_type support. |
| **process\_task** | Step Functions (ProcessTask state) | Executes task-type-specific transformation logic. |
| **store\_result** | Step Functions (StoreResult state) | Persists processed output to S3 results bucket; updates DynamoDB. |

## **6.3 Data Model — DynamoDB Tasks Table**

| Attribute | Type | Description |
| :---- | :---- | :---- |
| **task\_id** | String (PK) | UUID v4 uniquely identifying the task. Partition key. |
| **task\_type** | String | Identifies the processing logic to apply (e.g., image\_resize). |
| **status** | String | Current lifecycle state: pending | processing | completed | failed. |
| **input\_file** | String | S3 URI of the uploaded input file. |
| **output\_file** | String | S3 URI of the processed result file (populated post-processing). |
| **parameters** | Map | Arbitrary task-specific configuration (e.g., target dimensions). |
| **created\_at** | String (ISO8601) | Timestamp when the task was first submitted. |
| **updated\_at** | String (ISO8601) | Timestamp of the most recent status update. |
| **error\_message** | String | Human-readable error description if the task failed. |

Global Secondary Index: status-index (partition key: status) — enables efficient queries by task lifecycle state.

# **7\. Infrastructure Requirements**

## **7.1 Infrastructure as Code**

All infrastructure components MUST be declared and managed using Terraform. Manual resource creation in the AWS console or via CLI is prohibited in production. The Terraform state MUST be stored in a remote backend (S3 \+ DynamoDB lock table).

## **7.2 Networking**

* A dedicated VPC MUST be provisioned for the platform.

* Public subnets MUST be defined for API Gateway endpoints.

* Private subnets MUST be defined for Lambda execution and data layer resources.

* Security groups MUST restrict inbound and outbound traffic to the minimum required ports and protocols.

## **7.3 Storage Resources**

| S3 Bucket | Purpose | Access Control |
| :---- | :---- | :---- |
| **uploads** | Stores raw input files submitted by API clients. | Write via pre-signed URL; read by Lambda worker role only. |
| **results** | Stores processed output files generated by pipeline workers. | Read by Lambda worker role; read via pre-signed URL for clients. |
| **logs** | Archives CloudWatch log exports for long-term retention. | Write by CloudWatch log delivery role; no client access. |
| **artifacts** | Hosts Lambda deployment ZIP packages. | Read by Lambda service during deployment; write by CI/CD role. |

## **7.4 Queue Configuration**

| Queue | Type | Configuration Notes |
| :---- | :---- | :---- |
| **task-queue** | Standard SQS Queue | Receives task messages from create\_task Lambda. Triggers Step Functions via SQS consumer. Visibility timeout: 300s. |
| **task-dlq** | Dead Letter Queue | Receives messages from task-queue after maxReceiveCount (default: 3\) failed attempts. Requires manual inspection and replay. |

## **7.5 IAM Role Definitions**

| Role Name | Trusted Principal | Permitted Actions (Summary) |
| :---- | :---- | :---- |
| **lambda-task-role** | lambda.amazonaws.com | dynamodb:PutItem, dynamodb:GetItem; sqs:SendMessage; logs:CreateLogGroup, logs:PutLogEvents |
| **lambda-worker-role** | lambda.amazonaws.com | s3:GetObject (uploads), s3:PutObject (results); dynamodb:UpdateItem; sns:Publish; logs:PutLogEvents |
| **step-function-role** | states.amazonaws.com | lambda:InvokeFunction for all pipeline Lambda ARNs |
| **api-gateway-role** | apigateway.amazonaws.com | lambda:InvokeFunction for create\_task and get\_task\_status |

# **8\. API Specification**

## **8.1 Base URL**

https://{api-id}.execute-api.{region}.amazonaws.com/{stage}

## **8.2 Endpoints**

### **POST /tasks — Submit a New Task**

Request Body (application/json):

{

  "task\_type": "image\_resize",

  "input\_file": "s3://uploads/example.png",

  "parameters": {

    "width": 400,

    "height": 300

  }

}

Success Response — 201 Created:

{

  "task\_id": "b7f3e1d2-...",

  "status": "pending",

  "created\_at": "2024-01-15T10:30:00Z"

}

Error Responses: 400 Bad Request (validation failure), 500 Internal Server Error.

### **GET /tasks/{task\_id} — Retrieve Task Status**

Path Parameter: task\_id (UUID)

Success Response — 200 OK:

{

  "task\_id": "b7f3e1d2-...",

  "status": "completed",

  "result\_url": "https://results.s3.amazonaws.com/...",

  "created\_at": "2024-01-15T10:30:00Z",

  "completed\_at": "2024-01-15T10:31:05Z"

}

Error Responses: 404 Not Found (unknown task\_id), 500 Internal Server Error.

# **9\. Deployment and Local Development**

## **9.1 Local Development Environment**

The local environment MUST replicate the production AWS architecture using the following stack:

* Docker and Docker Compose for container orchestration.

* LocalStack (Community or Pro edition) for AWS service emulation.

* Terraform with the AWS provider configured to target LocalStack endpoints.

The following AWS services MUST be emulated by LocalStack:

* S3

* SQS

* Lambda

* API Gateway

* DynamoDB

* SNS

* Step Functions

* CloudWatch

* IAM

## **9.2 Deployment Workflow**

| Step | Command | Description |
| :---- | :---- | :---- |
| **1** | **terraform init** | Initialize Terraform working directory; download providers and configure remote state backend. |
| **2** | **terraform plan** | Generate and review an execution plan. All changes MUST be reviewed before apply. |
| **3** | **terraform apply** | Provision all infrastructure resources. Requires explicit approval in CI/CD pipelines. |
| **4** | **Upload artifacts** | Package Lambda functions as ZIP archives and upload to the S3 artifacts bucket. |
| **5** | **terraform apply (update)** | Re-apply Terraform to update Lambda function code references after artifact upload. |

# **10\. Testing Requirements**

## **10.1 Unit Tests**

* Each Lambda function MUST have unit test coverage for its handler logic.

* Business logic MUST be separated from AWS SDK calls to enable testability without LocalStack.

* Minimum target: 80% line coverage per Lambda function.

## **10.2 Integration Tests**

Integration tests MUST verify the following workflows against a running LocalStack environment:

1. API Gateway \-\> Lambda (create\_task) \-\> DynamoDB persistence \-\> SQS message delivery.

2. SQS consumer \-\> Step Functions execution trigger.

3. Step Functions \-\> Lambda invocation chain \-\> S3 result storage \-\> DynamoDB status update.

## **10.3 End-to-End Tests**

At least one end-to-end test scenario MUST exercise the complete task lifecycle:

4. Submit a task via POST /tasks.

5. Poll GET /tasks/{task\_id} until status reaches 'completed' or 'failed'.

6. Verify result file presence in the S3 results bucket.

7. Verify SNS notification was published to the appropriate topic.

## **10.4 Error Scenario Tests**

* Test DLQ routing: submit a task with an invalid input file and confirm it routes to task-dlq after retry exhaustion.

* Test Lambda retry behavior by simulating a transient failure and confirming Step Functions retries up to the configured maximum.

# **11\. Error Handling Strategy**

## **11.1 Lambda Retry Policy**

All Lambda functions invoked asynchronously MUST be configured with the following retry policy:

* Maximum retry attempts: 2

* Retry backoff: exponential with jitter

* Maximum event age: 3600 seconds (1 hour)

## **11.2 Dead Letter Queue**

Messages that exceed the configured maxReceiveCount on task-queue MUST be automatically forwarded to task-dlq. Operations teams MUST be alerted via a CloudWatch alarm when the task-dlq ApproximateNumberOfMessagesVisible metric exceeds 0\.

DLQ messages MUST be processed manually or via a controlled replay mechanism after root cause analysis.

## **11.3 Step Functions Error Handling**

Each state in the Step Functions workflow MUST define:

* A Retry configuration for transient errors (e.g., Lambda.ServiceException, Lambda.TooManyRequestsException).

* A Catch configuration to transition to a terminal failure state and trigger the NotifyUser state with failure details.

## **11.4 HTTP Error Responses**

| HTTP Status | Condition | Response Body |
| :---- | :---- | :---- |
| **400** | Request validation failure | {"error": "VALIDATION\_ERROR", "message": "\<detail\>"} |
| **404** | task\_id not found in DynamoDB | {"error": "NOT\_FOUND", "message": "Task not found"} |
| **500** | Unhandled Lambda exception | {"error": "INTERNAL\_ERROR", "message": "An internal error occurred"} |

# **12\. Future Extensions**

## **12.1 Authentication and Authorization**

A future version of the platform SHOULD integrate Amazon Cognito for user identity management. API Gateway endpoints SHOULD be protected by a Cognito User Pool authorizer, replacing any open endpoints.

## **12.2 Content Delivery**

Result files in S3 SHOULD be served via Amazon CloudFront to improve download latency for geographically distributed clients and reduce direct S3 egress costs.

## **12.3 Container-Based Workers**

For compute-intensive task types exceeding Lambda's 15-minute execution limit, processing workers SHOULD be migrated to Amazon Elastic Container Service (ECS) using Fargate launch type, preserving the same Step Functions orchestration contract.

## **12.4 Event Replay and Audit**

Integration of Amazon EventBridge SHOULD be considered to provide a durable event bus for audit trails, replay capability, and cross-account event routing.

# **13\. Acceptance Criteria**

The system is considered production-ready when all of the following criteria are met:

| \# | Acceptance Criterion | Status |
| :---- | :---- | :---- |
| **1** | Complete platform infrastructure deploys from a clean state using terraform apply with zero manual steps. | Pending |
| **2** | A task can be submitted via POST /tasks and returns a 201 response with a valid task\_id. | Pending |
| **3** | Task status transitions from pending through processing to completed (or failed) and is reflected in GET /tasks/{id}. | Pending |
| **4** | Processed results are stored in the S3 results bucket and accessible via the result\_url in the status response. | Pending |
| **5** | An SNS notification is published to the appropriate topic upon task completion and task failure. | Pending |
| **6** | All Lambda execution logs are queryable in CloudWatch Logs. | Pending |
| **7** | Failed tasks (after retry exhaustion) are routed to task-dlq and do not block queue processing. | Pending |
| **8** | All Terraform resources pass terraform validate and terraform plan with no errors before apply. | Pending |
| **9** | Unit tests pass for all Lambda functions with at least 80% line coverage. | Pending |
| **10** | End-to-end test completes successfully in the LocalStack environment. | Pending |

