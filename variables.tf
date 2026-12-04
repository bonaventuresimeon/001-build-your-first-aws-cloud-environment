variable "aws_region" {
  description = "AWS Region in which the network foundation will be created."
  type        = string
  default     = "us-east-1"

  validation {
    condition     = length(trimspace(var.aws_region)) > 0
    error_message = "aws_region must not be empty."
  }
}

variable "aws_profile" {
  description = "Optional AWS CLI profile name. Leave empty to use the standard AWS credential chain."
  type        = string
  default     = ""
}

variable "project_name" {
  description = "Short lowercase name used in resource tags."
  type        = string
  default     = "first-cloud-environment"

  validation {
    condition     = can(regex("^[a-z0-9-]{3,32}$", var.project_name))
    error_message = "project_name must contain 3–32 lowercase letters, digits, or hyphens."
  }
}

variable "environment" {
  description = "Environment label applied to resources."
  type        = string
  default     = "lab"

  validation {
    condition     = contains(["lab", "dev", "test", "staging", "prod"], var.environment)
    error_message = "environment must be lab, dev, test, staging, or prod."
  }
}

variable "vpc_cidr" {
  description = "IPv4 CIDR for the VPC; must have room for the subnet allocation."
  type        = string
  default     = "10.20.0.0/16"

  validation {
    condition     = can(cidrsubnet(var.vpc_cidr, 8, 101))
    error_message = "vpc_cidr must be a valid IPv4 network large enough for at least 102 subnets after adding 8 bits."
  }
}
