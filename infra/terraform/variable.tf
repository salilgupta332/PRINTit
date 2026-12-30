variable "vpc_cidr" {
  description = "The CIDR block for the VPC"
  default     = "10.0.0.0/16"
}

variable "public_subnets_cidr" {
    description = "The CIDR block for the public subnet"
    default     = ["10.0.1.0/24" , "10.0.2.0/24"]
}

variable "private_subnets_cidr" {
    description = "The CIDR block for the private subnet"
    default     = ["10.0.3.0/24" , "10.0.4.0/24"]
}   

variable "azs" {
  default = ["ap-south-1a", "ap-south-1b"]
}
