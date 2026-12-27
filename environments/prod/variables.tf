variable "app_name" {
  description = "The name of the application"
  type        = string

}


variable "default_node_size" {
  description = "The default node size for the EKS cluster"
  type        = string

}

variable "default_nodegroup_desire_node_count" {
  description = "The default number of nodes to start with"
  type        = number
}

variable "default_nodegroup_max_node_count" {
  description = "The maximum number of nodes in the node group"
  type        = number
}

variable "default_nodegroup_min_node_count" {
  description = "The minimum number of nodes in the node group"
  type        = number
}

variable "datadog_api_key" {
  type    = string
  default = "1234567890"
}
