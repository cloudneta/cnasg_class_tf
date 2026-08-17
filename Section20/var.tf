variable "NickName" {
  description = "Your Nickname. Used as a prefix for globally-unique resource names."
  type        = string
}

variable "TargetRegion" {
  description = "AWS region where the resources will be created."
  type        = string
  default     = "ap-northeast-2"
}

variable "AvailabilityZone" {
  description = "Availability zone for the single public subnet."
  type        = string
  default     = "ap-northeast-2a"
}

variable "VpcBlock" {
  description = "CIDR block for the VPC."
  type        = string
  default     = "192.168.0.0/16"
}

variable "PublicSubnetBlock" {
  description = "CIDR block for the single public subnet hosting the IMDSv1 demo instance."
  type        = string
  default     = "192.168.1.0/24"
}

variable "MyInstanceType" {
  description = "EC2 instance type."
  type        = string
  default     = "t2.nano"
  validation {
    condition     = contains(["t2.nano", "t2.micro", "t2.small", "t3.nano", "t3.micro", "t3.small"], var.MyInstanceType)
    error_message = "Invalid instance type."
  }
}
