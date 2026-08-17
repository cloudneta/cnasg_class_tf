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
    condition     = contains(["t2.nano", "t2.small", "t2.medium", "t3.micro", "t3.small", "t3.medium"], var.MyInstanceType)
    error_message = "Invalid instance type. Valid options are t2.nano, t2.small, t2.medium, t3.micro, t3.small, t3.medium."
  }
}

variable "NodeInstanceType" {
  description = "EC2 instance type for Frontend/Backend nodes (k3s 구동을 고려해 admin보다 넉넉하게)."
  type        = string
  default     = "t3.medium"
  validation {
    condition     = contains(["t2.medium", "t3.micro", "t3.small", "t3.medium", "t3.large"], var.NodeInstanceType)
    error_message = "Invalid instance type. Valid options are t2.medium, t3.micro, t3.small, t3.medium, t3.large."
  }
}

variable "K3sToken" {
  description = "k3s cluster join token (실습 편의를 위한 고정 토큰 - 실무에서는 자동생성 토큰 사용을 권장)."
  type        = string
  default     = "cnasg-lab-fixed-token-14"
  sensitive   = true
}

variable "NodePassword" {
  description = "Frontend/Backend 노드 root 계정 SSH 패스워드 (Before 단계 - 실습 편의 목적, Teleport 적용 후 22번 포트는 봉인 예정)."
  type        = string
  default     = "cnasg1234!"
  sensitive   = true
}

variable "TargetRegion" {
  description = "AWS region where the resources will be created."
  type        = string
  default     = "ap-northeast-2"
}

variable "availability_zones" {
  description = "List of availability zones."
  type        = list(string)
  default     = ["ap-northeast-2a", "ap-northeast-2c", "ap-northeast-2d"]
}

variable "VpcBlock" {
  description = "CIDR block for the VPC."
  type        = string
  default     = "192.168.0.0/16"
}

variable "public_subnet_blocks" {
  description = "List of CIDR blocks for the public subnet (LAB-ADMIN / Teleport Proxy)."
  type        = list(string)
  default     = ["192.168.1.0/24"]
}

variable "private_subnet_blocks" {
  description = "List of CIDR blocks for the private subnets (Frontend/Backend 존)."
  type        = list(string)
  default     = ["192.168.11.0/24", "192.168.12.0/24"]
}
