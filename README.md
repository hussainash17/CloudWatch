# CloudTasker

> Event-Driven Cloud Processing Platform

CloudTasker is a cloud-native backend platform that accepts, queues, processes, and notifies users about long-running asynchronous tasks including document processing, image transformation, report generation, and data pipeline operations.

## Architecture

```
Client → API Gateway → Lambda (CreateTask) → DynamoDB + SQS
                                                         ↓
                                              Step Functions Pipeline
                                              ↓     ↓     ↓     ↓
                                          Validate Download Process Store
                                                                    ↓
                                                              S3 Results
                                                                    ↓
                                                              SNS Notify
```

## Tech Stack

| Layer | Service | Purpose |
|-------|---------|---------|
| API | API Gateway | REST endpoints |
| Compute | Lambda (Python) | Serverless functions |
| Workflow | Step Functions | Pipeline orchestration |
| Queue | SQS | Task buffering |
| Storage | S3 | File input/output |
| Database | DynamoDB | Task metadata |
| Notifications | SNS | Completion/failure alerts |
| IaC | Terraform | Infrastructure management |
| Local Dev | LocalStack | AWS emulation |

## Quick Start

### Prerequisites
- Docker & Docker Compose
- Python 3.11+
- Terraform 1.5+
- `awslocal` CLI (`pip install awscli-local`)

### 1. Start LocalStack
```bash
docker compose up -d
```

### 2. Deploy Infrastructure
```bash
cd infra/terraform
terraform init
terraform apply -var-file=environments/local/terraform.tfvars -auto-approve
```

### 3. Package & Deploy Lambdas
```bash
make build
make deploy
```

### 4. Test the API
```bash
# Submit a task
curl -X POST http://localhost:4566/restapis/<api-id>/local/_user_request_/tasks \
  -H "Content-Type: application/json" \
  -d '{"task_type": "image_resize", "input_file": "s3://uploads/test.png", "parameters": {"width": 400, "height": 300}}'

# Check status
curl http://localhost:4566/restapis/<api-id>/local/_user_request_/tasks/{task_id}
```

## Project Structure

```
CloudTasker/
├── src/lambdas/          # Lambda function handlers + shared utilities
├── infra/terraform/      # Terraform modules (10 modules)
├── state_machine/        # Step Functions ASL definition
├── scripts/              # Build, deploy, and test scripts
├── tests/                # Unit, integration, and E2E tests
└── docs/                 # SRS and architecture documentation
```

## API Endpoints

| Method | Path | Description |
|--------|------|-------------|
| POST | `/tasks` | Submit a new task |
| GET | `/tasks/{task_id}` | Retrieve task status |
| POST | `/upload` | Generate pre-signed upload URL |

## Development

```bash
make build          # Package Lambda functions
make deploy         # Deploy to LocalStack
make test           # Run all tests
make test-unit      # Run unit tests only
make test-e2e       # Run end-to-end tests
make clean          # Clean build artifacts
```

## Testing

- **Unit tests**: 80% line coverage target per Lambda (uses `moto` for mocking)
- **Integration tests**: Workflow verification against LocalStack
- **E2E tests**: Full task lifecycle validation

## Documentation

- [SRS v1.0](docs/CloudTasker_SRS_v1.0.docx.md) — System Requirements Specification
