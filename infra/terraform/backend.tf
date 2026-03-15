# ──────────────────────────────────────────────
# Backend Configuration
# ──────────────────────────────────────────────
# For local development, use local backend.
# For production, configure S3 + DynamoDB locking.
# ──────────────────────────────────────────────

# Default: local backend for development
# Uncomment the block below for production S3 remote backend:

# terraform {
#   backend "s3" {
#     bucket         = "cloudtasker-terraform-state"
#     key            = "terraform.tfstate"
#     region         = "us-east-1"
#     dynamodb_table = "cloudtasker-terraform-locks"
#     encrypt        = true
#   }
# }
