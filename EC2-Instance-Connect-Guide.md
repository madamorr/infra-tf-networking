# EC2 Instance Connect Setup Guide

## 🖥️ **Browser-Based SSH Access via AWS Console**

EC2 Instance Connect allows you to SSH into your instances directly from the AWS Console using your browser - no need for SSH keys or terminal!

## 🔧 **Required Configuration**

### 1. **Security Group Configuration**

Your `allowed_ssh_cidrs` must include the AWS EC2 Instance Connect IP ranges for your region:

```hcl
# In terraform.tfvars
allowed_ssh_cidrs = [
  "YOUR_IP_ADDRESS/32",        # Your local IP for direct SSH
  "18.206.107.24/29",         # EC2 Instance Connect us-east-1 (primary region)
  # Add other regions if needed
]
```

### 2. **EC2 Instance Connect IP Ranges by Region**

| Region                       | CIDR Block          | Region Code    |
| ---------------------------- | ------------------- | -------------- |
| **US East (N. Virginia)**    | `18.206.107.24/29`  | us-east-1      |
| **US East (Ohio)**           | `3.16.146.0/29`     | us-east-2      |
| **US West (N. California)**  | `13.52.6.112/29`    | us-west-1      |
| **US West (Oregon)**         | `18.237.140.160/29` | us-west-2      |
| **Canada (Central)**         | `35.183.92.176/29`  | ca-central-1   |
| **Europe (Ireland)**         | `18.202.216.48/29`  | eu-west-1      |
| **Europe (London)**          | `3.8.37.24/29`      | eu-west-2      |
| **Europe (Paris)**           | `35.180.112.80/29`  | eu-west-3      |
| **Europe (Frankfurt)**       | `18.184.138.224/29` | eu-central-1   |
| **Asia Pacific (Seoul)**     | `13.209.1.56/29`    | ap-northeast-2 |
| **Asia Pacific (Tokyo)**     | `3.112.23.0/29`     | ap-northeast-1 |
| **Asia Pacific (Sydney)**    | `13.239.158.0/29`   | ap-southeast-2 |
| **Asia Pacific (Singapore)** | `13.250.186.128/29` | ap-southeast-1 |

### 3. **Instance Requirements**

For EC2 Instance Connect to work, your EC2 instances need:

```hcl
# Example EC2 instance configuration
resource "aws_instance" "example" {
  # ... other configuration ...

  # EC2 Instance Connect requires this
  user_data = <<-EOF
    #!/bin/bash
    yum update -y
    yum install -y ec2-instance-connect
  EOF

  # Or for Ubuntu/Debian:
  # user_data = <<-EOF
  #   #!/bin/bash
  #   apt-get update
  #   apt-get install -y ec2-instance-connect
  # EOF
}
```

## 🚀 **How to Use EC2 Instance Connect**

### **Step 1: Deploy Infrastructure**

```bash
terraform apply
```

### **Step 2: Launch EC2 Instance**

- Deploy your VM in one of the private subnets
- Use the security group created by this Terraform configuration
- Ensure EC2 Instance Connect is installed (via user_data)

### **Step 3: Connect via AWS Console**

1. Go to **EC2 Console** → **Instances**
2. Select your instance
3. Click **Connect**
4. Choose **EC2 Instance Connect**
5. Click **Connect** (opens browser-based SSH terminal)

## 🔒 **Security Best Practices**

### **Option 1: Minimal Security (Current Default)**

```hcl
allowed_ssh_cidrs = [
  "0.0.0.0/0"  # Allows SSH from anywhere - NOT recommended for production
]
```

### **Option 2: Your IP + EC2 Instance Connect (Recommended)**

```hcl
allowed_ssh_cidrs = [
  "YOUR_PUBLIC_IP/32",         # Your specific IP address
  "18.237.140.160/29",         # EC2 Instance Connect for your region
]
```

### **Option 3: Corporate Network + EC2 Instance Connect**

```hcl
allowed_ssh_cidrs = [
  "203.0.113.0/24",            # Your corporate network CIDR
  "18.206.107.24/29",         # EC2 Instance Connect us-east-1
]
```

### **Option 4: Multiple Regions (if you manage from different regions)**

```hcl
allowed_ssh_cidrs = [
  "YOUR_PUBLIC_IP/32",
  "18.206.107.24/29",          # EC2 Instance Connect us-east-1
  "18.237.140.160/29",         # EC2 Instance Connect us-west-2
  "18.202.216.48/29",          # EC2 Instance Connect eu-west-1
]
```

## 📋 **Quick Setup for Your Current Region (us-east-1)**

Update your `terraform.tfvars`:

```hcl
allowed_ssh_cidrs = [
  "YOUR_IP_ADDRESS/32",        # Replace with your actual IP
  "18.206.107.24/29",         # EC2 Instance Connect us-east-1
]
```

## 🛠️ **Troubleshooting**

### **Can't Connect via Browser?**

1. ✅ Check security group allows port 22 from EC2 Instance Connect CIDR
2. ✅ Verify instance has `ec2-instance-connect` package installed
3. ✅ Ensure you're connecting from the correct AWS region
4. ✅ Check instance is in running state
5. ✅ Verify IAM permissions for EC2 Instance Connect

### **Alternative Connection Methods**

If browser SSH doesn't work, you can still use:

- **AWS CLI**: `aws ec2-instance-connect send-ssh-public-key`
- **Traditional SSH**: With your own SSH key pair
- **AWS Systems Manager Session Manager**: No SSH required

## 🔗 **Useful Links**

- [EC2 Instance Connect Documentation](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/ec2-instance-connect.html)
- [EC2 Instance Connect IP Ranges](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/ec2-instance-connect-prerequisites.html#ec2-instance-connect-setup-security-group)
- [AWS Systems Manager Session Manager](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager.html) (Alternative to SSH)

## 💡 **Pro Tip**

For maximum security and convenience, consider using **AWS Systems Manager Session Manager** instead of SSH. It doesn't require opening port 22 at all and provides audit logging!
