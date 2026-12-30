#!/usr/bin/env bash
# Creates the S3 bucket for Terraform remote state (CLI) and writes envs/dev/backend.hcl
set -euo pipefail
STUDENT="${STUDENT:-taha}"; PROJECT="${PROJECT:-hackathon-01}"; REGION="${AWS_REGION:-ap-southeast-2}"
export AWS_DEFAULT_REGION="$REGION"
ACCOUNT="$(aws sts get-caller-identity --query Account --output text)"
BUCKET="${STUDENT}-${PROJECT}-tfstate-${ACCOUNT}"
if ! aws s3api head-bucket --bucket "$BUCKET" 2>/dev/null; then
  aws s3api create-bucket --bucket "$BUCKET" --create-bucket-configuration LocationConstraint="$REGION" >/dev/null
fi
aws s3api put-bucket-versioning --bucket "$BUCKET" --versioning-configuration Status=Enabled
aws s3api put-bucket-encryption --bucket "$BUCKET" --server-side-encryption-configuration '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'
aws s3api put-public-access-block --bucket "$BUCKET" --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
aws s3api put-bucket-tagging --bucket "$BUCKET" --tagging "TagSet=[{Key=Project,Value=$PROJECT},{Key=Student,Value=$STUDENT},{Key=Env,Value=dev},{Key=ManagedBy,Value=aws-cli}]"
DIR="$(cd "$(dirname "$0")/.." && pwd)/envs/dev"
cat > "$DIR/backend.hcl" <<HCL
bucket       = "$BUCKET"
key          = "dev/terraform.tfstate"
region       = "$REGION"
encrypt      = true
use_lockfile = true
HCL
echo "State bucket: $BUCKET (wrote $DIR/backend.hcl)"
