variable "mi_role_arn" {
  type = string
}

variable "cluster_name" {
  default = "myapp-app-cluster"
}

variable "datadog_api_key" {
  description = "Your Datadog API key"
  type        = string
}