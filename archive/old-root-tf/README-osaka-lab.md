# Private Fake Service Lab — AWS Packer, S3 Gateway Endpoint & SSM Session Manager

> **Current layout: multi-region Hub & Spoke (Singapore, Tokyo, Ireland)**
>
> ![Multi-region hub and spoke architecture](docs/architecture-multiregion.svg)
>
> ```
> singapore/  tokyo/  ireland/   one Terraform root per region (own state)
>   hub-vpc.tf            Hub VPC, subnet, route table
>   spoke-vpcs.tf         Spoke VPC 1 + 2
>   peering.tf            Spoke1<->Hub, Spoke2<->Hub (same region)
>   security-groups.tf    Hub endpoint SG, spoke instance SGs
>   vpc-endpoints.tf      ssm, ssmmessages, ec2messages, s3 (private DNS off)
>   route53-phz.tf        Private hosted zones -> endpoint IPs, attached to hub + spokes
>   iam.tf                SSM role + instance profile
>   spoke-instances.tf    One instance per spoke
>   variables.tf          ONLY file that differs per region (region, CIDRs, AMI)
> cross-region-peering/
>   peering-singapore-{tokyo,ireland}.tf            Hub <-> Hub
>   peering-{tokyo,ireland}-spokes-singapore-hub.tf  Each Tokyo/Ireland spoke -> Singapore hub
>   remote-spokes-security-groups.tf                 443 allowed spoke -> Singapore endpoints
>   remote-spokes-dns.tf                             Singapore PHZs attached to Tokyo/Ireland spokes
> shared/                 install-ssm-agent.sh.tftpl (user_data for all regions)
> archive/old-root-tf/    previous single-region files (reference only)
> ```
>
> | Region | Hub | Spoke 1 | Spoke 2 |
> |---|---|---|---|
> | Singapore | 10.0.0.0/16 | 10.10.0.0/16 | 10.20.0.0/16 |
> | Tokyo | 10.1.0.0/16 | 10.11.0.0/16 | 10.21.0.0/16 |
> | Ireland | 10.2.0.0/16 | 10.12.0.0/16 | 10.22.0.0/16 |
>
> **Deploy order:** `singapore/` → `tokyo/` → `ireland/` → `cross-region-peering/`
> (`terraform init && terraform apply` in each). **Destroy in reverse order.**
>
> The sections below describe the original Osaka lab.

## 1. Overview

This repository demonstrates how to set up AWS Systems Manager Session Manager for secure shell access to private EC2 instances without requiring SSH keys, bastion hosts, or direct internet connectivity. The infrastructure is built using Terraform and showcases best practices for secure, private instance management in AWS.

The lab also demonstrates service-to-service communication between Customer, Account, and Statement applications using private IP addresses.

### Architecture
![AWS Lab Architecture](docs/architecture.png)

**AWS Region:** `ap-northeast-3` (Osaka)

**Application Flow:**

```text
Developer Laptop
       |
       | SSM Port Forwarding
       | localhost:9001
       v
Customer EC2 (:9001)
       |
       | TCP 9002
       v
Account EC2 (:9002)
       |
       | TCP 9003
       v
Statement EC2 (:9003)
```

**SSM Agent Installation Flow:**

```text
Private EC2
     |
     | HTTPS Request
     v
S3 Gateway Endpoint
     |
     v
Amazon S3
     |
     | SSM Agent Package Response
     v
S3 Gateway Endpoint
     |
     v
Private EC2
     |
     v
Install and Start SSM Agent
```

---

## 2. Objectives

- Build custom AWS AMIs using Packer.
- Remove SSM Agent from the custom AMIs.
- Install SSM Agent through an S3 Gateway Endpoint.
- Deploy three private EC2 instances.
- Configure AWS Systems Manager Session Manager.
- Create dedicated Security Groups for each application.
- Establish private communication between Customer, Account, and Statement services.
- Access Customer UI from a local laptop using SSM port forwarding.
- Understand the difference between S3 Gateway Endpoints and SSM Interface Endpoints.

---

## 3. AWS Infrastructure

| Resource | Configuration |
|---|---|
| AWS Region | ap-northeast-3 |
| VPC | frontend-vpc |
| EC2 Instances | 3 Private EC2 Instances |
| Application | Fake Service |
| Container Image | nicholasjackson/fake-service:v0.23.1 |
| AMI Builder | Packer |
| Agent Installation | Amazon S3 |
| S3 Endpoint | Gateway Endpoint |
| SSM Connectivity | Interface VPC Endpoints |
| Remote Access | AWS Systems Manager Session Manager |

### Private EC2 Instances

| Instance | Service | AMI | Application Port |
|---|---|---|---|
| EC2 01 | Customer | lab-customer-fakeservice | 9001 |
| EC2 02 | Account | lab-account-fakeservice | 9002 |
| EC2 03 | Statement | lab-statement-fakeservice | 9003 |

All three instances use private subnets and an IAM Instance Profile with the `AmazonSSMManagedInstanceCore` policy.

---

## 4. Packer — Custom AMI Creation

Packer is used to build reusable custom AMIs.

### Custom AMIs

1. `lab-customer-fakeservice`
2. `lab-account-fakeservice`
3. `lab-statement-fakeservice`

### AMI Configuration

The custom images include:

- Ubuntu operating system.
- Docker installation.
- Fake Service Docker image.
- Application-specific Docker container configuration.

**Important:** SSM Agent is removed from all three custom AMIs so it can be installed and configured during the next deployment stage.

---

## 5. S3 Gateway Endpoint — SSM Agent Installation

The S3 Gateway Endpoint allows private EC2 instances to download the SSM Agent installation package from Amazon S3 without requiring a NAT Gateway for this S3 access.

### Terraform Configuration

```hcl
resource "aws_vpc_endpoint" "s3_gateway" {
  vpc_id            = aws_vpc.frontend_vpc.id
  service_name      = "com.amazonaws.${var.region}.s3"
  vpc_endpoint_type = "Gateway"

  route_table_ids = [
    aws_route_table.frontend_private_rtb01.id,
    aws_route_table.frontend_private_rtb02.id,
    aws_route_table.frontend_private_rtb03.id
  ]

  tags = {
    Name        = "${var.frontend_prefix}-s3-gateway-endpoint"
    environment = var.frontend_environment
  }
}
```

### Download Process

1. EC2 User Data executes the SSM Agent download command.
2. EC2 sends an HTTPS request to Amazon S3.
3. The private route table directs S3 traffic to the S3 Gateway Endpoint.
4. The Gateway Endpoint routes the request to Amazon S3.
5. Amazon S3 returns the SSM Agent package.
6. The package travels back through the S3 Gateway Endpoint to the EC2 instance.
7. EC2 installs and starts SSM Agent.

### Ubuntu Installation Commands

```bash
wget -O /tmp/amazon-ssm-agent.deb \
  https://s3.${REGION}.amazonaws.com/amazon-ssm-${REGION}/latest/debian_amd64/amazon-ssm-agent.deb

sudo dpkg -i /tmp/amazon-ssm-agent.deb

sudo systemctl enable --now amazon-ssm-agent
```

**Important:** The S3 Gateway Endpoint provides access to Amazon S3 only. It does not provide connectivity to AWS Systems Manager APIs or Session Manager data channels.

---

## 6. AWS Systems Manager — Session Manager

Session Manager provides secure access to private EC2 instances without requiring:

- Public IP addresses.
- SSH inbound rules.
- Bastion hosts.
- Direct inbound access from the laptop.

### IAM Instance Profile

Attach the following AWS managed policy to the EC2 instance role:

```text
AmazonSSMManagedInstanceCore
```

Attach the IAM Instance Profile to all three EC2 instances.

### SSM Interface VPC Endpoints

Create the following Interface VPC Endpoints:

| Endpoint | Purpose |
|---|---|
| com.amazonaws.ap-northeast-3.ssm | Systems Manager API communication |
| com.amazonaws.ap-northeast-3.ssmmessages | Session Manager data channel |

Enable Private DNS for the endpoints.

The SSM Endpoint Security Group must allow inbound TCP 443 from `session_manager_sg`.

The EC2 instances must be able to send outbound TCP 443 to the endpoint security group.

### PC to AWS SSM Connection Flow

```text
Developer Laptop
       |
       v
AWS CLI
       |
       v
Session Manager Plugin
       |
       | 1. StartSession API
       v
SSM Public API Endpoint
ssm.ap-northeast-3.amazonaws.com
       |
       v
AWS Systems Manager
       |
       | Session setup
       v
Public ssmmessages Endpoint
ssmmessages.ap-northeast-3.amazonaws.com
       |
       | WebSocket Data Channel
       v
Session Manager Plugin
```

### Private EC2 to AWS SSM Connection Flow

```text
Private EC2
     |
     v
SSM Agent
     |
     | HTTPS / WSS TCP 443
     v
SSM Interface VPC Endpoint
     |
     v
AWS Systems Manager
```

The laptop uses public AWS service endpoints, while private EC2 instances use VPC Interface Endpoints.

---

## 7. Security Groups

Dedicated Security Groups are used to control application communication.

### Customer Security Group

```text
Name: customer_sg

Inbound:
- No application inbound rule required for this flow.

Outbound:
- TCP 9002 → Account SG
```

### Account Security Group

```text
Name: account_sg

Inbound:
- TCP 9002 ← Customer SG

Outbound:
- TCP 9003 → Statement SG
```

### Statement Security Group

```text
Name: statement_sg

Inbound:
- TCP 9003 ← Account SG

Outbound:
- No application outbound rule required for this flow.
```

### Session Manager Security Group

```text
Name: session_manager_sg

Attached to:
- Customer EC2
- Account EC2
- Statement EC2

Outbound:
- TCP 443 → SSM Endpoint SG

Inbound:
- No application inbound ports required.
```

### SSM Endpoint Security Group

```text
Name: ssm_endpoint_sg

Inbound:
- TCP 443 ← session_manager_sg

Attached to:
- SSM Interface VPC Endpoints
```

Security Groups are stateful, so response traffic for allowed connections is automatically permitted.

---

## 8. Application Deployment and Upstream Communication

The Fake Service applications communicate through private IP addresses.

### Customer Service

```text
Service Name: customer
Port: 9001
Upstream:
http://ACCOUNT_PRIVATE_IP:9002
```

### Account Service

```text
Service Name: account
Port: 9002
Upstream:
http://STATEMENT_PRIVATE_IP:9003
```

### Statement Service

```text
Service Name: statement
Port: 9003
Upstream:
No upstream service
```

### Communication Flow

```text
Customer :9001
     |
     | UPSTREAM_URIS
     v
Account Private IP :9002
     |
     | UPSTREAM_URIS
     v
Statement Private IP :9003
```

Terraform references the private IP addresses of the target instances when configuring the upstream service URLs.

---

## 9. Access Customer UI Using SSM Port Forwarding

The Customer application is deployed in a private EC2 instance, so it cannot be accessed directly through a public IP.

Use SSM port forwarding from the local laptop.

### Step 1 — Start SSM Port Forwarding

Run this command in a new terminal on the local Ubuntu laptop:

```bash
aws ssm start-session \
  --target CUSTOMER_INSTANCE_ID \
  --document-name AWS-StartPortForwardingSession \
  --parameters '{"portNumber":["9001"],"localPortNumber":["9001"]}' \
  --region ap-northeast-3 \
  --profile lesson-prod-admin
```

### Step 2 — Open Customer UI

Open the browser:

```text
http://localhost:9001/ui/
```

### Step 3 — Keep the Session Running

Keep the port-forwarding terminal open while accessing the Customer UI.

The browser communicates with the local forwarded port, and the Session Manager Plugin forwards the traffic to Customer EC2 port 9001.

---

## 10. Testing and Verification

### Verify connecting SSM session to instance

```bash
session start
aws ssm start-session \
  --target [instance-id] \
  --region ap-northeast-3 \
  --profile lesson-prod-admin
```

### Verify SSM Agent Status

```bash
sudo systemctl status amazon-ssm-agent
```

### Verify Docker Containers

```bash
sudo docker ps -a
```

### Verify Customer Service

```bash
curl http://localhost:9001
```

### Verify Account Service

```bash
curl http://localhost:9002
```

### Verify Statement Service

```bash
curl http://localhost:9003
```

### Test Customer to Account

Run from Customer EC2:

```bash
curl http://ACCOUNT_PRIVATE_IP:9002
```

### Test Account to Statement

Run from Account EC2:

```bash
curl http://STATEMENT_PRIVATE_IP:9003
```

### Verify Session Manager in PC Terminal

```bash
aws ssm describe-instance-information \
  --region ap-northeast-3 \
  --profile lesson-prod-admin
```

Check that all three instances are registered and online.

---

## 11. Important Concepts Learned

| Concept | Description |
|---|---|
| Packer | Builds reusable custom AMIs |
| AMI | Template used to launch EC2 instances |
| S3 Gateway Endpoint | Provides private access to Amazon S3 |
| SSM Agent | Runs on EC2 and communicates with Systems Manager |
| IAM Instance Profile | Provides AWS permissions to EC2 |
| SSM Interface Endpoint | Provides private connectivity to SSM services |
| Session Manager | Provides secure access to private EC2 |
| Session Manager Plugin | Establishes the local session and data channel |
| Port Forwarding | Allows access to private application ports from a local laptop |

---

## 12. Final Lab Architecture Summary

This lab demonstrates a complete private application deployment using AWS infrastructure.

- Built three custom application AMIs using Packer.
- Removed SSM Agent from the custom AMIs.
- Deployed three private EC2 instances.
- Created an S3 Gateway Endpoint for SSM Agent installation.
- Installed SSM Agent through EC2 User Data.
- Configured IAM Instance Profiles and SSM Interface Endpoints.
- Configured dedicated application Security Groups.
- Established Customer → Account → Statement communication using private IP addresses.
- Connected to private EC2 instances using AWS Systems Manager Session Manager.
- Accessed Customer UI from a local laptop using SSM port forwarding.

**Final Result:** Successfully deployed and accessed a three-tier Fake Service application in private AWS subnets without requiring public IP addresses or inbound SSH access.

---

## What This Repository Is About

This project provides a complete infrastructure-as-code solution for:

- **Secure Remote Access**: Connect to private EC2 instances using AWS Session Manager without exposing them to the internet
- **Zero Trust Architecture**: No SSH keys, no bastion hosts, no direct internet access required
- **Custom AMI Integration**: Demonstrates how to install SSM Agent on custom AMIs that don't have it pre-installed
- **VPC Endpoints**: Private connectivity to AWS services without internet gateway dependency
- **S3 Gateway Endpoint**: Cost-effective S3 access for downloading SSM Agent packages