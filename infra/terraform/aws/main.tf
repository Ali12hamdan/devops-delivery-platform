terraform {
  required_version = ">= 1.7"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

variable "region" {
  type    = string
  default = "us-east-1"
}
variable "ami" {
  description = "Approved x86_64 Linux image in the selected region."
  type        = string
  validation {
    condition     = can(regex("^ami-[0-9a-f]{17}$", var.ami))
    error_message = "Supply a full AMI ID."
  }
}
variable "subnet_id" {
  type = string
}
variable "security_group_id" {
  type = string
}

provider "aws" {
  region = var.region
}

resource "aws_instance" "app_server" {
  ami                         = var.ami
  instance_type               = "t3.micro"
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = [var.security_group_id]
  associate_public_ip_address = false
  metadata_options {
    http_tokens = "required"
  }
  root_block_device {
    encrypted = true
  }
  tags = {
    Name    = "clock-host"
    Project = "moscow-clock"
  }
}

output "private_ip" {
  value = aws_instance.app_server.private_ip
}
