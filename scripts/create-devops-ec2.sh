#!/usr/bin/env bash
# D1: Creates the DevOps EC2 (key pair, SG, ingress, IAM role, instance) using ONLY the AWS CLI.
set -euo pipefail

STUDENT="${STUDENT:-taha}"
PROJECT="${PROJECT:-hackathon-01}"
REGION="${AWS_REGION:-ap-southeast-2}"
INSTANCE_TYPE="${INSTANCE_TYPE:-t3.medium}"
NAME="${STUDENT}-devops"
KEY_NAME="${NAME}-key"
KEY_FILE="$HOME/.ssh/${KEY_NAME}.pem"
SG_NAME="${NAME}-sg"
ROLE_NAME="${NAME}-role"
PROFILE_NAME="${NAME}-profile"
export AWS_DEFAULT_REGION="$REGION"

MY_IP="$(curl -s https://checkip.amazonaws.com | tr -d '[:space:]')/32"
echo ">> Your IP: $MY_IP | Region: $REGION"

TAGS_KV="Key=Project,Value=${PROJECT} Key=Student,Value=${STUDENT} Key=Env,Value=devops Key=ManagedBy,Value=aws-cli"
tagspec() { echo "ResourceType=$1,Tags=[{Key=Name,Value=$2},{Key=Project,Value=${PROJECT}},{Key=Student,Value=${STUDENT}},{Key=Env,Value=devops},{Key=ManagedBy,Value=aws-cli}]"; }

# 1) Key pair
if ! aws ec2 describe-key-pairs --key-names "$KEY_NAME" >/dev/null 2>&1; then
  mkdir -p "$HOME/.ssh"
  aws ec2 create-key-pair --key-name "$KEY_NAME" --key-type rsa \
    --tag-specifications "$(tagspec key-pair "$KEY_NAME")" \
    --query KeyMaterial --output text > "$KEY_FILE"
  chmod 400 "$KEY_FILE"
  echo ">> Key pair created: $KEY_FILE"
else
  echo ">> Key pair $KEY_NAME already exists"
fi

# 2) Security group (default VPC)
VPC_ID="$(aws ec2 describe-vpcs --filters Name=isDefault,Values=true --query 'Vpcs[0].VpcId' --output text)"
SG_ID="$(aws ec2 describe-security-groups --filters Name=group-name,Values="$SG_NAME" Name=vpc-id,Values="$VPC_ID" --query 'SecurityGroups[0].GroupId' --output text)"
if [ "$SG_ID" = "None" ]; then
  SG_ID="$(aws ec2 create-security-group --group-name "$SG_NAME" --description "DevOps EC2 - my IP only" \
    --vpc-id "$VPC_ID" --tag-specifications "$(tagspec security-group "$SG_NAME")" --query GroupId --output text)"
  # 3) Ingress rules: only my IP
  for PORT in 22 8080 3000 9090; do
    aws ec2 authorize-security-group-ingress --group-id "$SG_ID" --protocol tcp --port "$PORT" --cidr "$MY_IP" >/dev/null
  done
  echo ">> SG created: $SG_ID"
fi

# 4) IAM role + instance profile (so Jenkins can run Terraform without access keys)
if ! aws iam get-role --role-name "$ROLE_NAME" >/dev/null 2>&1; then
  aws iam create-role --role-name "$ROLE_NAME" \
    --assume-role-policy-document '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"ec2.amazonaws.com"},"Action":"sts:AssumeRole"}]}' \
    --tags $TAGS_KV >/dev/null
  aws iam attach-role-policy --role-name "$ROLE_NAME" --policy-arn arn:aws:iam::aws:policy/PowerUserAccess
fi
if ! aws iam get-instance-profile --instance-profile-name "$PROFILE_NAME" >/dev/null 2>&1; then
  aws iam create-instance-profile --instance-profile-name "$PROFILE_NAME" --tags $TAGS_KV >/dev/null
  aws iam add-role-to-instance-profile --instance-profile-name "$PROFILE_NAME" --role-name "$ROLE_NAME"
  echo ">> Waiting for IAM propagation..."; sleep 15
fi

# 5) Instance (Ubuntu 22.04 via public SSM parameter)
AMI_ID="$(aws ssm get-parameter --name /aws/service/canonical/ubuntu/server/22.04/stable/current/amd64/hvm/ebs-gp2/ami-id --query Parameter.Value --output text)"
EXISTING="$(aws ec2 describe-instances --filters Name=tag:Name,Values="${NAME}-ec2" Name=instance-state-name,Values=pending,running,stopped --query 'Reservations[0].Instances[0].InstanceId' --output text)"
if [ "$EXISTING" != "None" ]; then
  INSTANCE_ID="$EXISTING"; echo ">> Instance already exists"
else
  INSTANCE_ID="$(aws ec2 run-instances --image-id "$AMI_ID" --instance-type "$INSTANCE_TYPE" \
    --key-name "$KEY_NAME" --security-group-ids "$SG_ID" --iam-instance-profile Name="$PROFILE_NAME" \
    --block-device-mappings 'DeviceName=/dev/sda1,Ebs={VolumeSize=30,VolumeType=gp3,DeleteOnTermination=true}' \
    --metadata-options HttpTokens=required,HttpPutResponseHopLimit=2 \
    --tag-specifications "$(tagspec instance "${NAME}-ec2")" "$(tagspec volume "${NAME}-ec2-root")" \
    --query 'Instances[0].InstanceId' --output text)"
fi
aws ec2 wait instance-running --instance-ids "$INSTANCE_ID"
PUBLIC_IP="$(aws ec2 describe-instances --instance-ids "$INSTANCE_ID" --query 'Reservations[0].Instances[0].PublicIpAddress' --output text)"

echo "=============================================="
echo "Instance ID : $INSTANCE_ID"
echo "Public IP   : $PUBLIC_IP"
echo "SSH         : ssh -i $KEY_FILE ubuntu@$PUBLIC_IP"
echo "=============================================="
