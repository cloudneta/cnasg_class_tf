variable "KeyName" {
  description = "Name of an existing EC2 KeyPair to enable SSH access to the instances."
  type        = string
}

variable "NickName" {
  description = "Your Nickname."
  type        = string
}

variable "SgIngressSshCidr" {
  description = "The IP address range that can be used to SSH to the EC2 instances."
  type        = string
  validation {
    condition     = can(regex("^(\\d{1,3})\\.(\\d{1,3})\\.(\\d{1,3})\\.(\\d{1,3})/(\\d{1,2})$", var.SgIngressSshCidr))
    error_message = "The SgIngressSshCidr value must be a valid IP CIDR range of the form x.x.x.x/x."
  }
}

variable "MyIamUserAccessKeyID" {
  description = "IAM User - AWS Access Key ID."
  type        = string
  sensitive   = true
}

variable "MyIamUserSecretAccessKey" {
  description = "IAM User - AWS Secret Access Key."
  type        = string
  sensitive   = true
}

variable "MyInstanceType" {
  description = "EC2 instance type."
  type        = string
  default     = "t2.nano"
  validation {
    condition     = contains(["t2.nano", "t2.small", "t2.medium", "t3.micro", "t3.small", "t3.medium","t3.large"], var.MyInstanceType)
    error_message = "Invalid instance type. Valid options are t2.nano, t2.small, t2.medium, t3.micro, t3.small, t3.medium, t3.large."
  }
}

variable "TargetRegion" {
  description = "AWS region where the resources will be created."
  type        = string
  default     = "ap-northeast-2"
}

variable "availability_zones" {
  description = "List of availability zones."
  type        = list(string)
  default     = ["ap-northeast-2a", "ap-northeast-2c"]
}

variable "FEVpcBlock" {
  description = "FE CIDR block for the VPC."
  type        = string
  default     = "192.168.0.0/16"
}

variable "FEpublic_subnet_blocks" {
  description = "List of FE CIDR blocks for the public subnets."
  type        = list(string)
  default     = ["192.168.1.0/24", "192.168.2.0/24"]
}

variable "FEprivate_subnet_blocks" {
  description = "List of FE CIDR blocks for the private subnets."
  type        = list(string)
  default     = ["192.168.11.0/24", "192.168.12.0/24"]
}

variable "BEVpcBlock" {
  description = "BE CIDR block for the VPC."
  type        = string
  default     = "10.10.0.0/16"
}

variable "BEpublic_subnet_blocks" {
  description = "List of BE CIDR blocks for the public subnets."
  type        = list(string)
  default     = ["10.10.1.0/24", "10.10.2.0/24"]
}

variable "BEprivate_subnet_blocks" {
  description = "List of BE CIDR blocks for the private subnets."
  type        = list(string)
  default     = ["10.10.11.0/24", "10.10.12.0/24"]
}