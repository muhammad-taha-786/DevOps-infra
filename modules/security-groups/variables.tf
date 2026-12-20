variable "name" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "devops_cidr" {
  description = "DevOps EC2 public IP /32 (SSH + node_exporter allowed only from here)"
  type        = string
}

variable "backend_port" {
  type    = number
  default = 5000
}

variable "db_port" {
  type    = number
  default = 3306
}
