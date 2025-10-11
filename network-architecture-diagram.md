# AWS Networking Infrastructure Diagram

Current digram is based on terraform.tfvars.example.. enjoy - MV

## Architecture Overview

```mermaid
graph TB
    Internet["🌐 Internet"]

    subgraph "AWS Region (us-east-1)"
        subgraph "VPC (10.0.0.0/16)"
            IGW["🚪 Internet Gateway"]

            subgraph "Availability Zone A (us-east-1a)"
                PubSubA["📡 Public Subnet<br/>10.0.1.0/24"]
                PrivSubA["🔒 Private Subnet<br/>10.0.10.0/24"]
                NATGW["🔄 NAT Gateway"]
            end

            subgraph "Route Tables"
                PubRT["📋 Public Route Table"]
                PrivRT["📋 Private Route Table"]
            end

            subgraph "Security Groups"
                DefSG["🛡️ Default VM Security Group<br/>SSH: 22 (EC2 Instance Connect)<br/>HTTP: 80<br/>HTTPS: 443<br/>Outbound: All"]
            end
        end
    end

    subgraph "Future VM Deployments"
        VM1["💻 VM Instance<br/>(Private Subnet)"]
        LB["⚖️ Load Balancer<br/>(Public Subnet)"]
    end

    Internet --> IGW
    IGW --> PubSubA
    PubSubA --> NATGW
    NATGW --> PrivSubA

    PubRT --> IGW
    PrivRT --> NATGW
    PubSubA -.-> PubRT
    PrivSubA -.-> PrivRT

    VM1 --> PrivSubA
    LB --> PubSubA

    VM1 -.-> DefSG
    LB -.-> DefSG

    classDef publicSubnet fill:#e1f5fe,stroke:#01579b,stroke-width:2px
    classDef privateSubnet fill:#f3e5f5,stroke:#4a148c,stroke-width:2px
    classDef gateway fill:#e8f5e8,stroke:#1b5e20,stroke-width:2px
    classDef vm fill:#fff3e0,stroke:#e65100,stroke-width:2px
    classDef security fill:#ffebee,stroke:#b71c1c,stroke-width:2px

    class PubSubA publicSubnet
    class PrivSubA privateSubnet
    class IGW,NATGW gateway
    class VM1,LB vm
    class DefSG security
```

## Network Flow Diagram

```mermaid
sequenceDiagram
    participant VM as VM in Private Subnet
    participant NAT as NAT Gateway
    participant IGW as Internet Gateway
    participant Internet as Internet

    Note over VM,Internet: Outbound Internet Access Flow
    VM->>NAT: 1. Send request to internet
    NAT->>IGW: 2. Forward request (NAT translation)
    IGW->>Internet: 3. Route to internet destination
    Internet->>IGW: 4. Response from internet
    IGW->>NAT: 5. Route response back
    NAT->>VM: 6. Forward response (reverse NAT)

    Note over VM,Internet: Inbound Access (via Load Balancer)
    Internet->>IGW: 7. Inbound request
    IGW->>NAT: 8. Route to Load Balancer (Public Subnet)
    Note over NAT: Load Balancer forwards to VMs
```

## Subnet CIDR Allocation

```mermaid
graph LR
    VPC["VPC: 10.0.0.0/16<br/>(65,536 IPs)"]

    subgraph "Current Deployment"
        PUB1["Public Subnet<br/>10.0.1.0/24<br/>(256 IPs)<br/>us-east-1a"]
        PRIV1["Private Subnet<br/>10.0.10.0/24<br/>(256 IPs)<br/>us-east-1a"]
    end

    subgraph "Available for Expansion"
        PUB2["Future Public Subnets<br/>10.0.2.0/24, 10.0.3.0/24, etc."]
        PRIV2["Future Private Subnets<br/>10.0.11.0/24, 10.0.12.0/24, etc."]
        RES["Many more subnets<br/>Available for growth"]
    end

    VPC --> PUB1
    VPC --> PRIV1
    VPC --> PUB2
    VPC --> PRIV2
    VPC --> RES
```

## Current Configuration (Cost-Optimized)

```mermaid
graph TB
    subgraph "Single-AZ Deployment (Cost-Optimized)"
        subgraph "AZ-A (us-east-1a)"
            PubA["Public Subnet<br/>10.0.1.0/24"]
            PrivA["Private Subnet<br/>10.0.10.0/24"]
            NATA["NAT Gateway<br/>(Single for cost savings)"]
            VMA["VM Instances<br/>(All in one AZ)"]
        end

        ALB["Load Balancer<br/>(Can span multiple AZs when needed)"]
    end

    Internet --> ALB
    ALB --> PubA
    PubA --> NATA
    NATA --> PrivA
    VMA --> PrivA

    classDef current fill:#c8e6c9,stroke:#2e7d32,stroke-width:3px
    classDef costOptimized fill:#fff3c4,stroke:#f57f17,stroke-width:2px
    class ALB,NATA current
    class PubA,PrivA,VMA costOptimized
```

## Future High Availability Option

```mermaid
graph TB
    subgraph "Multi-AZ Deployment (High Availability)"
        subgraph "AZ-A (us-east-1a)"
            PubA["Public Subnet A"]
            PrivA["Private Subnet A"]
            NATA["NAT Gateway A"]
            VMA["VM Instance A"]
        end

        subgraph "AZ-B (us-east-1b)"
            PubB["Public Subnet B"]
            PrivB["Private Subnet B"]
            NATB["NAT Gateway B<br/>(Optional for HA)"]
            VMB["VM Instance B"]
        end

        ALB["Application Load Balancer<br/>(Spans both AZs)"]
    end

    Internet --> ALB
    ALB --> PubA
    ALB --> PubB
    PubA --> NATA
    PubB --> NATB
    NATA --> PrivA
    NATB --> PrivB
    VMA --> PrivA
    VMB --> PrivB

    classDef ha fill:#c8e6c9,stroke:#2e7d32,stroke-width:3px
    classDef future fill:#e1f5fe,stroke:#01579b,stroke-width:2px
    class ALB,NATA,NATB ha
    class PubA,PubB,PrivA,PrivB,VMA,VMB future
```

## Cost Optimization Options

````mermaid
graph LR
    subgraph "Cost Levels"
        CURRENT["💰 Current Setup<br/>Single AZ + NAT Gateway<br/>~$45/month<br/>(Your Configuration)"]
        HA["💰💰 High Availability<br/>Multi-AZ + Multiple NAT<br/>~$90/month<br/>(Future Option)"]
        MINIMAL["💲 Minimal Cost<br/>No NAT Gateway<br/>~$5/month<br/>(No private internet)"]
    end

    CURRENT --> |"Add redundancy"| HA
    CURRENT --> |"Remove NAT"| MINIMAL
    MINIMAL --> |"Add NAT back"| CURRENT
```

## Security Zones

```mermaid
graph TB
    subgraph "Security Zones"
        subgraph "DMZ (Public Subnets)"
            LB["Load Balancers"]
            BASTION["Bastion Hosts"]
            NAT["NAT Gateways"]
        end

        subgraph "Application Tier (Private Subnets)"
            WEB["Web Servers"]
            APP["Application Servers"]
        end

        subgraph "Database Tier (Private Subnets)"
            DB["Database Servers"]
            CACHE["Cache Servers"]
        end
    end

    Internet --> LB
    Internet --> BASTION
    LB --> WEB
    LB --> APP
    BASTION --> WEB
    BASTION --> APP
    BASTION --> DB
    WEB --> APP
    APP --> DB
    APP --> CACHE

    NAT --> |"Outbound only"| WEB
    NAT --> |"Outbound only"| APP
    NAT --> |"Outbound only"| DB
````

## Legend

- 🌐 **Internet**: Public internet
- 🚪 **Internet Gateway**: Provides internet access to VPC
- 🔄 **NAT Gateway**: Enables outbound internet for private subnets
- 📡 **Public Subnet**: Resources with public IP addresses
- 🔒 **Private Subnet**: Resources without direct internet access
- 💻 **VM Instance**: Virtual machines (EC2 instances)
- ⚖️ **Load Balancer**: Distributes traffic across multiple instances
- 🛡️ **Security Group**: Virtual firewall rules
- 📋 **Route Table**: Controls traffic routing

## Key Features

- ✅ **Internet Access**: VMs in private subnets can access internet via NAT Gateway
- ✅ **High Availability**: Resources spread across multiple Availability Zones (us-east-1a, us-east-1b)
- ✅ **Security**: Private subnets protect VMs from direct internet access
- ✅ **Scalability**: Easy to add more subnets and instances
- ✅ **Cost Optimized**: Configurable NAT Gateway setup based on requirements
- ✅ **Region Optimized**: Deployed in us-east-1 (N. Virginia) for lowest costs and best service availability

## Regional Configuration (us-east-1)

This infrastructure is configured for **US East 1 (N. Virginia)** region, which offers:

- 🏆 **Lowest AWS costs** - Most cost-effective region for most services
- 🚀 **Latest services first** - New AWS features typically launch here first
- 🌐 **Best internet connectivity** - Optimal latency to major internet exchanges
- 📊 **Highest capacity** - Largest selection of instance types and availability
- 🔐 **EC2 Instance Connect**: Browser SSH access via IP range `18.206.107.24/29`

### Availability Zones Used:

- **us-east-1a**: Primary AZ for first subnet pair
- **us-east-1b**: Secondary AZ for high availability and load distribution
