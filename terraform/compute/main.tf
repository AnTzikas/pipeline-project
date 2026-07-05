# --- Find the latest Ubuntu 24.04 AMI (a data source: reads, never creates) ---
data "aws_ami" "ubuntu" {
    most_recent = true
    owners      = ["099720109477"] # Canonical's official AWS account ID

    filter {
        name   = "name"
        values = ["ubuntu/images/hvm-ssd*/ubuntu-noble-24.04-amd64-server-*"]
    }

    filter {
        name   = "virtualization-type"
        values = ["hvm"]
    }
}

# --- Upload ONLY the public key ---
resource "aws_key_pair" "this" {
    key_name   = "${var.name_prefix}-key"
    public_key = file(pathexpand(var.public_key_path))
}

# --- One security group for all nodes ---
resource "aws_security_group" "nodes" {
    name        = "${var.name_prefix}-nodes"
    description = "k3s nodes: SSH/API from operator, web from world, all traffic between nodes"
    vpc_id      = var.vpc_id

    ingress {
        description = "HTTP from world"
        from_port   = 80
        to_port     = 80
        protocol    = "tcp"
        cidr_blocks = ["0.0.0.0/0"]
    }

    ingress {
        description = "HTTPS from world"
        from_port   = 443
        to_port     = 443
        protocol    = "tcp"
        cidr_blocks = ["0.0.0.0/0"]
    }

    # Everything between nodes in THIS SG (k3s API 6443, flannel VXLAN 8472/udp,
    # kubelet 10250, pod-to-pod). self = true means "source is this same SG".
    ingress {
        description = "All traffic between cluster nodes"
        from_port   = 0
        to_port     = 0
        protocol    = "-1"
        self        = true
    }

    egress {
        description = "All outbound"
        from_port   = 0
        to_port     = 0
        protocol    = "-1"
        cidr_blocks = ["0.0.0.0/0"]
    }

      tags = { Name = "${var.name_prefix}-nodes" }
}

# --- The three EC2 instances ---
resource "aws_instance" "node" {
    for_each = var.nodes

    ami                    = data.aws_ami.ubuntu.id
    instance_type          = var.instance_type
    subnet_id              = var.subnets_by_az[each.value.az]
    key_name               = aws_key_pair.this.key_name
    vpc_security_group_ids = [aws_security_group.nodes.id]
    iam_instance_profile   = aws_iam_instance_profile.ssm.name

    root_block_device {
        volume_size           = 20
        volume_type           = "gp3"
        delete_on_termination = true # <-- kills the EBS-surviving-deletion credit trap
    }

    tags = {
        Name = "${var.name_prefix}-${each.key}"
        Role = each.value.role
    }
}

# --- IAM role letting nodes register with SSM (outbound; no inbound SSH needed) ---
data "aws_iam_policy_document" "ec2_assume" {
    statement {
        actions = ["sts:AssumeRole"]
        principals {
        type        = "Service"
        identifiers = ["ec2.amazonaws.com"]
        }
    }
}

resource "aws_iam_role" "ssm" {
    name               = "${var.name_prefix}-ssm-role"
    assume_role_policy = data.aws_iam_policy_document.ec2_assume.json
}

resource "aws_iam_role_policy_attachment" "ssm_core" {
    role       = aws_iam_role.ssm.name
    policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "ssm" {
    name = "${var.name_prefix}-ssm-profile"
    role = aws_iam_role.ssm.name
}