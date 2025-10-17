#!/bin/bash

# Script to set up AWS Parameter Store values for Terraform networking project
# Usage: ./setup-parameter-store.sh [environment]

set -e

ENVIRONMENT=${1:-dev}
echo "🔧 Setting up Parameter Store for environment: $ENVIRONMENT"

# Check if AWS CLI is configured
if ! aws sts get-caller-identity > /dev/null 2>&1; then
    echo "❌ Error: AWS CLI not configured. Please run 'aws configure' first."
    exit 1
fi

AWS_REGION=$(aws configure get region || echo "us-east-1")
echo "📍 Using AWS Region: $AWS_REGION"

# Function to create or update parameter
create_parameter() {
    local name=$1
    local value=$2
    local type=${3:-String}
    local description=$4
    
    echo "📝 Setting parameter: $name = $value"
    
    # Check if parameter exists
    if aws ssm get-parameter --name "$name" > /dev/null 2>&1; then
        # Update existing parameter
        aws ssm put-parameter \
            --name "$name" \
            --value "$value" \
            --type "$type" \
            --overwrite \
            --description "$description" > /dev/null
        echo "✅ Updated existing parameter: $name"
    else
        # Create new parameter
        aws ssm put-parameter \
            --name "$name" \
            --value "$value" \
            --type "$type" \
            --description "$description" > /dev/null
        echo "✅ Created new parameter: $name"
    fi
}

echo ""
echo "🌐 Creating networking infrastructure parameters..."

# Core project settings
create_parameter "/networking/project-name" \
    "mv-tf-infra-networking-$ENVIRONMENT" \
    "String" \
    "Project name for Terraform networking infrastructure"

create_parameter "/networking/environment" \
    "$ENVIRONMENT" \
    "String" \
    "Environment name (dev, staging, prod)"

# Security settings (you should customize these!)
echo ""
echo "🔐 Setting up security parameters..."

# Get user's current public IP for SSH access
USER_IP=$(curl -s https://ipinfo.io/ip 2>/dev/null || echo "0.0.0.0")
if [ "$USER_IP" != "0.0.0.0" ]; then
    SSH_CIDRS="$USER_IP/32,18.206.107.24/29"
    echo "🔍 Detected your public IP: $USER_IP"
else
    SSH_CIDRS="18.206.107.24/29"
    echo "⚠️  Could not detect your public IP. Using EC2 Instance Connect only."
fi

create_parameter "/networking/allowed-ssh-cidrs" \
    "$SSH_CIDRS" \
    "StringList" \
    "CIDR blocks allowed for SSH access (your IP + EC2 Instance Connect)"

# Networking configuration
echo ""
echo "🏗️ Setting up networking configuration..."

if [ "$ENVIRONMENT" = "prod" ]; then
    # Production settings: High availability
    create_parameter "/networking/enable-nat-gateway" "true" "String" "Enable NAT Gateway for private subnet internet access"
    create_parameter "/networking/nat-gateway-count" "2" "String" "Number of NAT Gateways (2 for HA in production)"
    create_parameter "/networking/enable-flow-logs" "true" "String" "Enable VPC Flow Logs for production monitoring"
    echo "🏆 Configured for PRODUCTION with high availability"
elif [ "$ENVIRONMENT" = "staging" ]; then
    # Staging settings: Balanced
    create_parameter "/networking/enable-nat-gateway" "true" "String" "Enable NAT Gateway for private subnet internet access"
    create_parameter "/networking/nat-gateway-count" "1" "String" "Number of NAT Gateways (1 for cost optimization)"
    create_parameter "/networking/enable-flow-logs" "false" "String" "Disable VPC Flow Logs for cost optimization"
    echo "⚖️ Configured for STAGING with cost optimization"
else
    # Development settings: Cost optimized
    create_parameter "/networking/enable-nat-gateway" "true" "String" "Enable NAT Gateway for private subnet internet access"
    create_parameter "/networking/nat-gateway-count" "1" "String" "Number of NAT Gateways (1 for cost optimization)"
    create_parameter "/networking/enable-flow-logs" "false" "String" "Disable VPC Flow Logs for cost optimization"
    echo "💻 Configured for DEVELOPMENT with maximum cost optimization"
fi

echo ""
echo "✅ Parameter Store setup completed!"
echo ""
echo "📋 Created parameters:"
aws ssm get-parameters-by-path --path "/networking" --query 'Parameters[].{Name:Name,Value:Value}' --output table

echo ""
echo "🎯 Next steps:"
echo "1. Review the parameters above and adjust if needed"
echo "2. Run your CodeBuild project - it will now use these Parameter Store values"
echo "3. If a parameter is missing, it will fall back to buildspec.yml environment variables"
echo ""
echo "🔧 To update a parameter:"
echo "aws ssm put-parameter --name '/networking/parameter-name' --value 'new-value' --overwrite"
echo ""
echo "🔍 To view all parameters:"
echo "aws ssm get-parameters-by-path --path '/networking' --recursive"
echo ""
echo "💡 Pro tip: Parameters in Parameter Store will override buildspec.yml values!"

if [ "$USER_IP" != "0.0.0.0" ]; then
    echo ""
    echo "🔐 Security note: SSH access configured for:"
    echo "   - Your current IP: $USER_IP/32"
    echo "   - EC2 Instance Connect: 18.206.107.24/29"
    echo ""
    echo "⚠️  If your IP changes, update with:"
    echo "aws ssm put-parameter --name '/networking/allowed-ssh-cidrs' --value 'NEW_IP/32,18.206.107.24/29' --overwrite"
fi