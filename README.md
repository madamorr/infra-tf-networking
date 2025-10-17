# AWS Networking Infrastructure with Terraform

This Terraform configuration creates a complete AWS networking infrastructure that supports VM deployments with internet access.

## Architecture Overview

The infrastructure includes:

- **VPC**: Virtual Private Cloud with DNS support
- **Public Subnets**: For resources that need direct internet access (load balancers, bastion hosts)
- **Private Subnets**: For VMs and application servers
- **Internet Gateway**: Provides internet access to public subnets
- **NAT Gateway**: Enables outbound internet access for private subnets
- **Route Tables**: Properly configured routing for internet access
- **Security Groups**: Default security group with basic rules for VMs
- **VPC Flow Logs**: Optional network monitoring (disabled by default)

## Network Topology

```
Internet
    |
Internet Gateway
    |
Public Subnets (with public IPs)
    |
NAT Gateway
    |
Private Subnets (VMs deployed here can access internet via NAT)
```

## Prerequisites

1. **AWS CLI configured** with appropriate credentials
2. **Terraform installed** (>= 1.0)
3. **Appropriate AWS permissions** to create VPC, subnets, gateways, etc.

## Quick Start

1. **Clone or download** this configuration
2. **Copy the example variables file**:
   ```bash
   cp terraform.tfvars.example terraform.tfvars
   ```
3. **Edit terraform.tfvars** with your specific requirements
4. **Initialize Terraform**:
   ```bash
   terraform init
   ```
5. **Plan the deployment**:
   ```bash
   terraform plan
   ```
6. **Apply the configuration**:
   ```bash
   terraform apply
   ```

## Repository Structure

This repository includes:

### **Core Terraform Files**

- `main.tf` - Main infrastructure configuration
- `variables.tf` - Variable definitions
- `outputs.tf` - Output values
- `terraform.tfvars.example` - Example configuration values

### **Configuration Files**

- `terraform.tfvars` - Your actual configuration (excluded from git)
- `.terraform.lock.hcl` - Terraform dependency lock file

### **Documentation**

- `README.md` - This file
- `network-architecture-diagram.md` - Network diagrams and architecture
- `EC2-Instance-Connect-Guide.md` - SSH access setup guide

### **Excluded Files** (see `.gitignore`)

- `*.tfstate*` - Terraform state files (contain sensitive data)
- `*.tfvars` - Variable files (may contain sensitive data)
- `.terraform/` - Terraform cache directory
- AWS credentials and temporary files

## Configuration Options

### Required Customizations

Edit `terraform.tfvars` and update:

- `aws_region`: Your preferred AWS region
- `project_name`: Your project name (used in resource naming)
- `allowed_ssh_cidrs`: Your IP address for SSH access (for security)

### Optional Customizations

- `vpc_cidr`: VPC CIDR block (default: 10.0.0.0/16)
- `public_subnet_count`: Number of public subnets (default: 1, cost-optimized)
- `private_subnet_count`: Number of private subnets (default: 1, cost-optimized)
- `enable_nat_gateway`: Enable NAT Gateway for private subnet internet access (default: true)
- `nat_gateway_count`: Number of NAT Gateways for HA (default: 1)
- `enable_flow_logs`: Enable VPC Flow Logs for monitoring (default: false)

## Security Considerations

1. **SSH Access**: By default, SSH (port 22) includes EC2 Instance Connect support. Current configuration allows access from `18.206.107.24/29` (EC2 Instance Connect) - update `allowed_ssh_cidrs` to include only your IP addresses for better security.

2. **Sensitive Files**: The `.gitignore` file excludes sensitive files from version control:

   - `*.tfvars` - May contain sensitive configuration data
   - `*.tfstate*` - Contains complete infrastructure state and sensitive values
   - AWS credentials and temporary files
   - Backend configuration files that may contain sensitive endpoints

3. **Security Groups**: The default security group includes:

   - SSH (port 22) - customize the allowed CIDRs
   - HTTP (port 80) - open to all
   - HTTPS (port 443) - open to all
   - All outbound traffic - allowed

4. **NAT Gateway**: Provides secure outbound internet access for private subnets without exposing VMs to inbound internet traffic.

## Cost Optimization

- **NAT Gateway**: Most expensive component (~$45/month per gateway). Set `enable_nat_gateway = false` if you don't need private subnet internet access.
- **Single NAT Gateway**: Use `nat_gateway_count = 1` for cost savings (less HA).
- **Flow Logs**: Additional CloudWatch charges. Keep `enable_flow_logs = false` unless needed.

## VM Deployment

After deploying this infrastructure, you can deploy VMs using the outputs:

```hcl
# Use these outputs in your VM configuration
data "terraform_remote_state" "networking" {
  backend = "local"  # or your backend configuration
  config = {
    path = "path/to/this/terraform.tfstate"
  }
}

# Deploy VMs in private subnets
resource "aws_instance" "app_server" {
  subnet_id              = data.terraform_remote_state.networking.outputs.private_subnet_ids[0]
  vpc_security_group_ids = [data.terraform_remote_state.networking.outputs.default_security_group_id]
  # ... other VM configuration
}
```

## Outputs

After deployment, you'll get important information including:

- VPC ID and CIDR
- Subnet IDs (public and private)
- Security Group ID
- NAT Gateway IPs
- All information needed for VM deployment

## High Availability

For production environments:

- Use `public_subnet_count = 2` and `private_subnet_count = 2` (spans multiple AZs)
- Set `nat_gateway_count = 2` for NAT Gateway redundancy
- Enable `enable_flow_logs = true` for network monitoring
- Update `additional_tags` with production-specific values
- Consider using multiple regions for disaster recovery

## Cleanup

To destroy all resources:

```bash
terraform destroy
```

## Troubleshooting

1. **Permission Errors**: Ensure your AWS credentials have VPC, EC2, and IAM permissions
2. **CIDR Conflicts**: If you get CIDR conflicts, adjust the `vpc_cidr` variable
3. **Region Issues**: Ensure your chosen region has at least 2 availability zones

## Support

## File Management

### **Ignored Files for Security**

Several files are excluded from git for security and customization:

- **Terraform state files** (`*.tfstate*`) - contain sensitive infrastructure details
- **Variable files** (`*.tfvars`) - may contain IP addresses, credentials
- **Automation scripts** (`*.ignore`) - require customization before use

### **Enabling Automation Features**

To use the full automation capabilities:

```bash
# Enable all automation features
for file in *.ignore; do
    newname=${file%.ignore}
    cp "$file" "$newname"
done

# Make scripts executable
chmod +x setup-parameter-store.sh create-codebuild.sh
```

## Support

For issues or questions about this configuration, check:

- Terraform AWS Provider documentation
- AWS VPC documentation
- Your organization's cloud infrastructure guidelines
