variable "region" {
  type    = string
  default = "ap-southeast-2"
}

variable "student" {
  type = string
}

variable "project" {
  type = string
}

variable "env" {
  type = string
}

variable "devops_cidr" {
  type = string
}

variable "key_name" {
  type = string
}

variable "app_instance_type" {
  type    = string
  default = "t3.micro"
}

variable "backend_port" {
  type    = number
  default = 5000
}

variable "db_engine" {
  type    = string
  default = "mysql"
}

variable "db_port" {
  type    = number
  default = 3306
}

variable "db_name" {
  type = string
}

variable "db_username" {
  type = string
}

variable "db_password" {
  description = "Supplied via TF_VAR_db_password (Jenkins credential). Never in Git."
  type        = string
  sensitive   = true
}
