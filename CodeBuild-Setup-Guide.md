# AWS CodeBuild Setup Guide for Networking Infrastructure

This guide walks you through setting up AWS CodeBuild to deploy your Terraform networking infrastructure.

## 🏗️ **What This BuildSpec Does**

The updated `buildspec.yml` is specifically configured for your networking project:

- **🌐 Deploys VPC infrastructure** in us-east-1
- **🔧 Configurable via environment variables**
- **📊 Provides detailed output** of created resources
- **🔄 Supports plan/apply/destroy** operations
- **💾 Caches Terraform state** and modules

## 🚀 **Quick Setup Instructions**

### **Step 1: Create CodeBuild Project**

You can use the existing `create-codebuild.sh` script or create manually:

```bash
# Make the script executable
chmod +x create-codebuild.sh

# Run the script (update it first with your project details)
./create-codebuild.sh
```

### **Step 2: Required IAM Permissions**

Your CodeBuild service role needs these permissions for networking resources:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": ["ec2:*", "logs:*", "iam:*", "s3:*"],
      "Resource": "*"
    }
  ]
}
```

### **Step 3: Environment Variables Configuration**

The buildspec includes these configurable variables:

| Variable                      | Default                  | Description                            |
| ----------------------------- | ------------------------ | -------------------------------------- |
| `TERRAFORM_ACTION`            | `apply`                  | Action to perform (apply/plan/destroy) |
| `TF_VAR_aws_region`           | `us-east-1`              | AWS region for deployment              |
| `TF_VAR_project_name`         | `mv-tf-infra-networking` | Project name for resource naming       |
| `TF_VAR_environment`          | `dev`                    | Environment (dev/staging/prod)         |
| `TF_VAR_vpc_cidr`             | `10.0.0.0/16`            | VPC CIDR block                         |
| `TF_VAR_public_subnet_count`  | `1`                      | Number of public subnets               |
| `TF_VAR_private_subnet_count` | `1`                      | Number of private subnets              |
| `TF_VAR_enable_nat_gateway`   | `true`                   | Enable NAT Gateway                     |
| `TF_VAR_nat_gateway_count`    | `1`                      | Number of NAT Gateways                 |
| `TF_VAR_enable_flow_logs`     | `false`                  | Enable VPC Flow Logs                   |
| `TF_VAR_allowed_ssh_cidrs`    | `["18.206.107.24/29"]`   | SSH access CIDR blocks                 |
| `TF_VAR_additional_tags`      | `{"Owner":"mv",...}`     | Additional resource tags               |

## 🔧 **Customizing Your Deployment**

### **For Production Environment:**

Override these environment variables in CodeBuild:

```bash
TF_VAR_environment=prod
TF_VAR_nat_gateway_count=2
TF_VAR_enable_flow_logs=true
```

### **For Cost-Optimized Development:**

```bash
TF_VAR_environment=dev
TF_VAR_public_subnet_count=1
TF_VAR_private_subnet_count=1
TF_VAR_enable_nat_gateway=false
```

### **For High Availability Production:**

```bash
TF_VAR_environment=prod
TF_VAR_public_subnet_count=2
TF_VAR_private_subnet_count=2
TF_VAR_nat_gateway_count=2
TF_VAR_enable_flow_logs=true
TF_VAR_additional_tags='{"Owner":"mv","Department":"engineering","CostCenter":"12345","Environment":"prod"}'
```

## 🎯 **Running Different Operations**

### **Deploy Infrastructure:**

Set environment variable: `TERRAFORM_ACTION=apply`

### **Plan Only (Review Changes):**

Set environment variable: `TERRAFORM_ACTION=plan`

### **Destroy Infrastructure:**

Set environment variable: `TERRAFORM_ACTION=destroy`

## � **Parameter Store + Environment Variable Fallback**

The buildspec.yml is configured with a **smart fallback mechanism**:

### **Priority Order (Highest to Lowest):**

1. **🥇 Parameter Store** - If parameter exists, use this value
2. **🥈 Environment Variables** - If Parameter Store is empty, use buildspec.yml values
3. **🥉 Terraform Defaults** - If neither exists, use variables.tf defaults

### **How It Works:**

```yaml
# In buildspec.yml:
env:
  parameter-store:
    TF_VAR_project_name: /networking/project-name # 🥇 First priority
  variables:
    TF_VAR_project_name: "mv-tf-infra-networking" # 🥈 Fallback value
```

### **Setting Up Parameter Store:**

**Option 1: Use the setup script (Recommended):**

```bash
# Make executable
chmod +x setup-parameter-store.sh

# Set up for development
./setup-parameter-store.sh dev

# Set up for production
./setup-parameter-store.sh prod
```

**Option 2: Manual setup:**

```bash
# Create parameters manually
aws ssm put-parameter --name "/networking/project-name" --value "my-custom-name" --type "String"
aws ssm put-parameter --name "/networking/allowed-ssh-cidrs" --value "YOUR_IP/32,18.206.107.24/29" --type "StringList"
aws ssm put-parameter --name "/networking/enable-flow-logs" --value "true" --type "String"
aws ssm put-parameter --name "/networking/additional-tags" --value '{"Owner":"your-name","Department":"your-dept","CostCenter":"your-cost-center"}' --type "String"
```

## 🔐 **Security Considerations**

### **SSH Access Configuration:**

The buildspec includes `allowed_ssh_cidrs` with EC2 Instance Connect support. You can customize it via:

1. **Use Parameter Store** (recommended):

   ```bash
   aws ssm put-parameter --name "/networking/allowed-ssh-cidrs" --value "YOUR_IP/32,18.206.107.24/29" --type "StringList"
   ```

2. **Or set as environment variable** in CodeBuild:
   ```bash
   TF_VAR_allowed_ssh_cidrs=["YOUR_IP/32","18.206.107.24/29"]
   ```

### **Backend Configuration:**

For production, configure remote state storage:

```bash
# Add to your Terraform configuration
terraform {
  backend "s3" {
    bucket = "your-terraform-state-bucket"
    key    = "networking/terraform.tfstate"
    region = "us-east-1"
  }
}
```

## 📊 **Build Output Explained**

After successful deployment, you'll see:

```
✅ AWS Networking Infrastructure deployment completed successfully!

🌐 Network Infrastructure Summary:
VPC ID: vpc-1234567890abcdef0
VPC CIDR: 10.0.0.0/16
Public Subnets: subnet-12345, subnet-67890
Private Subnets: subnet-abcde, subnet-fghij
NAT Gateway IPs: 54.123.45.67
Security Group ID: sg-0987654321fedcba

🎯 Next Steps:
1. Your VPC and subnets are ready for VM deployment
2. Use the Security Group ID for your EC2 instances
3. Deploy VMs in private subnets for internet access via NAT Gateway
4. Use public subnets for load balancers or bastion hosts
```

## 🛠️ **Troubleshooting**

### **Common Issues:**

1. **Permissions Error:**

   - Ensure CodeBuild role has EC2 and VPC permissions
   - Check IAM policies are correctly attached

2. **Region Issues:**

   - Verify `TF_VAR_aws_region` matches your desired region
   - Ensure you have service quotas in the target region

3. **CIDR Conflicts:**

   - Change `TF_VAR_vpc_cidr` if 10.0.0.0/16 conflicts with existing VPCs

4. **NAT Gateway Costs:**
   - Set `TF_VAR_enable_nat_gateway=false` for development to save costs

### **Viewing Logs:**

- Go to **CodeBuild Console** → **Build History** → **View Logs**
- Or use AWS CLI: `aws logs get-log-events --log-group-name /aws/codebuild/your-project-name`

## 🎉 **Success Criteria**

After a successful build, you should have:

- ✅ VPC with proper CIDR
- ✅ Public and private subnets across multiple AZs
- ✅ Internet Gateway for public access
- ✅ NAT Gateway for private subnet internet access (if enabled)
- ✅ Route tables properly configured
- ✅ Security group ready for VM deployment
- ✅ All resources properly tagged

Your AWS networking foundation is now ready for VM deployment! 🚀
