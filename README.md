# Highly Available AWS Web Application with CloudFormation Nested Stacks

## Project Overview

This project demonstrates the design and implementation of a modular, highly available and scalable AWS web application infrastructure using AWS CloudFormation and Infrastructure as Code (IaC).

The architecture is designed to address a common infrastructure challenge: a web application running on a single EC2 instance, creating a single point of failure.

The solution uses an Application Load Balancer, EC2 Auto Scaling Group, private subnets across two Availability Zones, NAT Gateways, IAM roles and CloudWatch-based scaling.

The entire infrastructure is managed through one root CloudFormation stack and five nested stacks.

**Project status:** Successfully deployed and tested on AWS. High Availability, Self-Healing, HTTP health checks, automatic Scale Out and Scale In verified.

## Architecture

```text
                         Internet
                            |
                    Internet Gateway
                            |
                 Application Load Balancer
                   Public Subnets (2 AZs)
                            |
                       Target Group
                            |
                    Auto Scaling Group
                      /           \
              Private Subnet 1   Private Subnet 2
                    |                  |
                EC2 Instance      EC2 Instance
                    |                  |
                NAT Gateway 1     NAT Gateway 2
                    |                  |
                Public Subnet 1    Public Subnet 2
```

The diagram represents the intended highly available configuration. The dev environment currently defaults to one EC2 instance, while prod defaults to two.

## AWS Services and Technologies

- AWS CloudFormation
- CloudFormation Nested Stacks
- Amazon VPC
- Public and Private Subnets
- Internet Gateway
- NAT Gateways and Elastic IPs
- Amazon EC2
- EC2 Launch Templates
- EC2 Auto Scaling
- Application Load Balancer
- Target Groups and Health Checks
- Amazon CloudWatch Metrics
- IAM Roles and Instance Profiles
- AWS Systems Manager
- Amazon S3
- AWS CLI
- Linux, Bash, Python and systemd
- Git and GitHub

## CloudFormation Architecture

The project is divided into six CloudFormation templates.

### Root Stack - root.yaml

Coordinates deployment of all five nested stacks.

Uses Parameters, Mappings, Outputs, Ref, GetAtt, Sub and FindInMap to configure resources and pass values between nested stacks.

### Network Stack - nested/network.yaml

Defines the networking infrastructure:

- VPC with CIDR 10.0.0.0/16
- Two public subnets across two Availability Zones
- Two private subnets across two Availability Zones
- Internet Gateway
- Two NAT Gateways
- Public and private route tables
- Route table associations
- VPC and subnet Outputs

### Security Stack - nested/security.yaml

Defines:

- ALB Security Group
- EC2 Security Group
- HTTP traffic from the ALB to EC2 only
- EC2 IAM Role
- EC2 Instance Profile
- AmazonSSMManagedInstanceCore permissions

### ALB Stack - nested/alb.yaml

Defines:

- Internet-facing Application Load Balancer
- Target Group
- HTTP Listener on port 80
- HTTP health checks on /health
- ALB DNS Name, ALB ARN and Target Group ARN Outputs

### Compute Stack - nested/compute.yaml

Defines:

- EC2 Launch Template
- Amazon Linux 2023 AMI selection through SSM Parameter Store
- Instance Type configuration
- EC2 Security Group and IAM Instance Profile
- EC2 instances without public IP addresses
- UserData application bootstrap
- Auto Scaling Group
- Desired, minimum and maximum instance capacity
- ELB health checks and instance replacement

### Scaling Stack - nested/scaling.yaml

Defines a Target Tracking Scaling Policy using the ASGAverageCPUUtilization CloudWatch metric.

The policy supports automatic scale-out and scale-in within configured Auto Scaling capacity limits.

## Environment Configuration

| Setting | Dev | Prod |
|---|---:|---:|
| Minimum EC2 instances | 1 | 2 |
| Desired EC2 instances | 1 | 2 |
| Maximum EC2 instances | 2 | 4 |
| Target average CPU | 60% | 50% |

These values are selected using CloudFormation Mappings and FindInMap.

The production configuration is designed to maintain at least two EC2 instances. The development configuration is optimized for lower cost and does not provide the same baseline availability.

## Repository Structure

```text
aws-cloudformation-high-availability/
├── root.yaml
├── nested/
│   ├── network.yaml
│   ├── security.yaml
│   ├── alb.yaml
│   ├── compute.yaml
│   └── scaling.yaml
├── scripts/
│   └── userdata.sh
└── README.md
```

## Web Application

The project includes a lightweight Python HTTP application.

Endpoints:

- / - Displays the application page and EC2 hostname.
- /health - Returns HTTP 200 when the application responds successfully.

The application is started and managed by systemd.

## Deployment

Prerequisites:

- AWS CLI v2
- AWS credentials or IAM Role with required permissions
- Amazon S3 bucket for nested templates
- Required CloudFormation, EC2, VPC, IAM, ELB and Auto Scaling permissions

Validate templates:

```bash
for file in root.yaml nested/*.yaml; do
  aws cloudformation validate-template \
    --template-body "file://$file"
done
```

Upload nested templates:

```bash
aws s3 sync nested/ \
  s3://aws-cfn-ha-760697107478-us-east-1/nested/ \
  --exclude "*" \
  --include "*.yaml"
```

Deploy the development environment:

```bash
aws cloudformation create-stack \
  --stack-name ha-webapp-dev \
  --template-body file://root.yaml \
  --parameters ParameterKey=Environment,ParameterValue=dev \
  --capabilities CAPABILITY_NAMED_IAM CAPABILITY_AUTO_EXPAND \
  --region us-east-1
```

The deployment example uses the S3 bucket configured for this project. For another AWS account, configure an accessible bucket and pass its name through TemplateBucketName.

## Testing Plan

The following runtime tests are planned and have not yet been confirmed as successful.

1. Deploy the root stack and confirm CREATE_COMPLETE.
2. Verify all five nested stacks.
3. Access the application using the ALB DNS name.
4. Verify the /health endpoint.
5. Verify EC2 registration in the Target Group.
6. Terminate an EC2 instance and observe ASG recovery.
7. Verify availability with multiple healthy EC2 instances.
8. Generate CPU load and observe scale-out.
9. Remove the load and observe scale-in.
10. Compare development and production configurations.
11. Test nested stack updates.
12. Inspect CloudFormation Events and rollback behavior.

## Security Considerations

- EC2 application instances are deployed in private subnets.
- EC2 instances do not receive public IPv4 addresses.
- The EC2 Security Group accepts application traffic only from the ALB Security Group.
- EC2 instances use IAM Roles instead of embedded access keys.
- IMDSv2 is required in the Launch Template.
- CloudFormation templates are stored in a private S3 bucket.
- The template bucket uses S3 server-side encryption.

The current application uses HTTP for demonstration purposes. Production internet-facing applications should generally use HTTPS with TLS certificates.

## Cost Considerations

This architecture uses billable AWS resources, including:

- NAT Gateways
- Application Load Balancer
- EC2 instances
- Public IPv4 addresses
- Data transfer and other applicable usage

Resources should be deleted after testing to avoid unnecessary charges.

## Cleanup

After completing testing:

```bash
aws cloudformation delete-stack \
  --stack-name ha-webapp-dev \
  --region us-east-1
```

Verify stack deletion and check for any remaining billable resources.

## Skills Demonstrated

- Infrastructure as Code
- Modular CloudFormation architecture
- Nested Stack dependencies
- AWS networking and routing
- Multi-AZ architecture design
- Security Groups and IAM
- EC2 bootstrap automation
- Auto Scaling and CloudWatch integration
- Load balancing and health checks
- Environment-specific configuration
- AWS CLI and Git workflows

## Project Roadmap

- [x] Create modular CloudFormation templates
- [x] Configure VPC, security, ALB, compute and scaling templates
- [x] Validate CloudFormation template syntax
- [x] Upload nested stack templates to Amazon S3
- [ ] Deploy the complete infrastructure
- [ ] Validate application availability
- [ ] Test EC2 recovery and scaling
- [ ] Test Dev/Prod deployments and rollback
- [ ] Add screenshots and verified test results

## Verified Deployment and Test Results

**Test date:** December 16, 2026
**AWS Region:** us-east-1
**Environment:** dev

### Infrastructure Deployment
- Root CloudFormation stack: CREATE_COMPLETE
- Subsequent infrastructure updates: UPDATE_COMPLETE
- Five nested stacks successfully deployed
- Application Load Balancer successfully routed traffic to EC2
- Application endpoint returned HTTP 200 OK
- Health check endpoint `/health` returned HTTP 200 OK

### High Availability
- Two EC2 instances deployed across us-east-1a and us-east-1b
- Both instances reached InService and Healthy status
- Application remained accessible through the ALB after one EC2 instance was terminated

### Self-Healing Test
- Manually terminated one EC2 instance to simulate failure
- Auto Scaling Group automatically launched a replacement
- Desired capacity of two instances was restored
- Both replacement and surviving instances reached Healthy status

### Automatic Scaling Test
- Target Tracking Scaling Policy configured with 60% target CPU utilization
- Generated controlled CPU load on two EC2 instances using AWS Systems Manager
- CloudWatch AlarmHigh entered ALARM state
- Auto Scaling automatically increased desired capacity from two to three
- All three EC2 instances reached InService and Healthy status
- After CPU utilization decreased, Auto Scaling automatically reduced desired capacity from three to two

### Troubleshooting
- Identified a curl and curl-minimal package conflict in Amazon Linux 2023
- Corrected CloudFormation Launch Template UserData
- Updated nested CloudFormation stack and performed an EC2 Instance Refresh
- Resolved HTTP 502 Bad Gateway caused by application startup failure

### Test Outcome
Deployment, HTTP health checks, multi-AZ instance placement, EC2 self-healing, CPU-based scale-out, and automatic scale-in were successfully verified.
