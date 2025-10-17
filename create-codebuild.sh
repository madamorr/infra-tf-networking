#!/bin/bash

# Script to create CodeBuild project for AWS Networking Infrastructure
# Usage: ./create-codebuild.sh <github-repo-url> <project-name>

set -e

# Check if required arguments are provided
if [ $# -lt 1 ]; then
    echo "Usage: $0 <github-repo-url> [project-name]"
    echo "Example: $0 https://github.com/username/infra-tf-networking"
    echo "Example: $0 https://github.com/username/infra-tf-networking my-networking-project"
    exit 1
fi

GITHUB_REPO_URL=$1
PROJECT_NAME=${2:-"aws-networking-infrastructure"}

echo "🌐 Creating CodeBuild project for AWS Networking Infrastructure"
echo "📦 GitHub Repository: $GITHUB_REPO_URL"
echo "🏗️  Project Name: $PROJECT_NAME"

# Check if AWS CLI is configured
if ! aws sts get-caller-identity > /dev/null 2>&1; then
    echo "❌ Error: AWS CLI not configured. Please run 'aws configure' first."
    exit 1
fi

echo "✅ AWS CLI configured"

# Get current AWS account ID and region
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
AWS_REGION=$(aws configure get region || echo "us-east-1")

echo "📍 AWS Account: $AWS_ACCOUNT_ID"
echo "🌍 AWS Region: $AWS_REGION"

# Create or get CodeBuild service role
echo "🔐 Setting up CodeBuild service role..."

ROLE_NAME="CodeBuildServiceRole-$PROJECT_NAME"

# Check if role exists
if aws iam get-role --role-name "$ROLE_NAME" > /dev/null 2>&1; then
    echo "✅ Using existing CodeBuild role: $ROLE_NAME"
    CODEBUILD_ROLE_ARN=$(aws iam get-role --role-name "$ROLE_NAME" --query 'Role.Arn' --output text)
else
    echo "� Creating new CodeBuild service role..."
    
    # Create trust policy
    cat > /tmp/codebuild-trust-policy.json << EOF
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Principal": {
                "Service": "codebuild.amazonaws.com"
            },
            "Action": "sts:AssumeRole"
        }
    ]
}
EOF

    # Create the role
    CODEBUILD_ROLE_ARN=$(aws iam create-role \
        --role-name "$ROLE_NAME" \
        --assume-role-policy-document file:///tmp/codebuild-trust-policy.json \
        --query 'Role.Arn' \
        --output text)

    # Create policy for networking resources
    cat > /tmp/codebuild-networking-policy.json << EOF
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Action": [
                "logs:CreateLogGroup",
                "logs:CreateLogStream",
                "logs:PutLogEvents"
            ],
            "Resource": "arn:aws:logs:*:*:*"
        },
        {
            "Effect": "Allow",
            "Action": [
                "ec2:*",
                "iam:*",
                "ssm:GetParameter",
                "ssm:GetParameters",
                "ssm:GetParametersByPath"
            ],
            "Resource": "*"
        }
    ]
}
EOF

    # Attach policies
    aws iam put-role-policy \
        --role-name "$ROLE_NAME" \
        --policy-name "NetworkingDeploymentPolicy" \
        --policy-document file:///tmp/codebuild-networking-policy.json

    # Attach AWS managed policy for CodeBuild
    aws iam attach-role-policy \
        --role-name "$ROLE_NAME" \
        --policy-arn "arn:aws:iam::aws:policy/AWSCodeBuildDeveloperAccess"

    echo "✅ Created CodeBuild role: $ROLE_NAME"
    
    # Clean up temp files
    rm -f /tmp/codebuild-trust-policy.json /tmp/codebuild-networking-policy.json
fi

echo "✅ CodeBuild Role ARN: $CODEBUILD_ROLE_ARN"

# Create the CodeBuild project
echo "🔨 Creating CodeBuild project..."

aws codebuild create-project \
    --name "$PROJECT_NAME" \
    --description "AWS Networking Infrastructure deployment with Terraform" \
    --source type=GITHUB,location="$GITHUB_REPO_URL",gitCloneDepth=1,buildspec=buildspec.yml \
    --artifacts type=NO_ARTIFACTS \
    --environment type=LINUX_CONTAINER,image=aws/codebuild/amazonlinux2-x86_64-standard:5.0,computeType=BUILD_GENERAL1_MEDIUM,privilegedMode=false,environmentVariables='[
        {"name":"TERRAFORM_ACTION","value":"apply","type":"PLAINTEXT"},
        {"name":"TF_VAR_aws_region","value":"'$AWS_REGION'","type":"PLAINTEXT"},
        {"name":"TF_VAR_project_name","value":"mv-tf-infra-networking","type":"PLAINTEXT"},
        {"name":"TF_VAR_environment","value":"dev","type":"PLAINTEXT"},
        {"name":"TF_VAR_vpc_cidr","value":"10.0.0.0/16","type":"PLAINTEXT"},
        {"name":"TF_VAR_public_subnet_count","value":"1","type":"PLAINTEXT"},
        {"name":"TF_VAR_private_subnet_count","value":"1","type":"PLAINTEXT"},
        {"name":"TF_VAR_enable_nat_gateway","value":"true","type":"PLAINTEXT"},
        {"name":"TF_VAR_nat_gateway_count","value":"1","type":"PLAINTEXT"},
        {"name":"TF_VAR_enable_flow_logs","value":"false","type":"PLAINTEXT"},
        {"name":"TF_VAR_allowed_ssh_cidrs","value":"[\"18.206.107.24/29\"]","type":"PLAINTEXT"},
        {"name":"TF_VAR_additional_tags","value":"{\"Owner\":\"mv\",\"Department\":\"engineering\",\"CostCenter\":\"12345\"}","type":"PLAINTEXT"}
    ]' \
    --service-role "$CODEBUILD_ROLE_ARN" \
    --timeout-in-minutes=30 \
    --badge-enabled

if [ $? -eq 0 ]; then
    echo ""
    echo "🎉 CodeBuild project '$PROJECT_NAME' created successfully!"
    echo ""
    echo "🌐 Network Infrastructure Configuration:"
    echo "   Region: $AWS_REGION"
    echo "   Project: mv-tf-infra-networking"
    echo "   VPC CIDR: 10.0.0.0/16"
    echo "   Public Subnets: 1 (cost-optimized)"
    echo "   Private Subnets: 1 (cost-optimized)"
    echo "   NAT Gateway: Enabled (1 gateway)"
    echo ""
    echo "📝 Next steps:"
    echo "1. 🌐 Go to AWS CodeBuild console to view your project"
    echo "2. 🔧 Customize environment variables if needed:"
    echo "   - TERRAFORM_ACTION (apply/plan/destroy)"
    echo "   - TF_VAR_enable_nat_gateway (true/false)"
    echo "   - TF_VAR_nat_gateway_count (1 for cost, 2+ for HA)"
    echo "3. 🚀 Run your first build to deploy the infrastructure"
    echo "4. 📋 Review Terraform outputs for VPC and subnet IDs"
    echo ""
    echo "🔗 AWS Console URLs:"
    echo "CodeBuild: https://console.aws.amazon.com/codesuite/codebuild/projects/$PROJECT_NAME/history"
    echo "VPC Console: https://console.aws.amazon.com/vpc/home?region=$AWS_REGION"
    echo ""
    echo "💡 Tips:"
    echo "- Set TERRAFORM_ACTION=plan to preview changes before applying"
    echo "- Use Parameter Store for sensitive values like SSH CIDRs"
    echo "- Monitor costs especially for NAT Gateway usage (~\$45/month each)"
else
    echo "❌ Failed to create CodeBuild project"
    exit 1
fi