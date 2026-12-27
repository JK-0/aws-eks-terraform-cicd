variable "aws_region" {
  description = "Region where main resources should be created."
  type        = string
  default     = "us-east-1"
}

variable "project_prefix" {
  description = "Project prefix for naming resources."
  type        = string
  default     = "myapp"
}

variable "tags" {
  type        = map(string)
  description = "Custom tags to apply to all resources."
  default = {
    "managed-by"  = "terraform"
    "environment" = "staging"
    "creator"     = "terraform-modules"
  }
}
