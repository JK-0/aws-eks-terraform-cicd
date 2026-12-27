variable "app_name" {
  type = string
}

variable "default_node_size" {
  type    = string
  default = "t3.medium"
}

variable "default_nodegroup_min_node_count" {
  type    = number
  default = 1
}

variable "default_nodegroup_max_node_count" {
  type    = number
  default = 3
}

variable "default_nodegroup_desire_node_count" {
  type    = number
  default = 2
}
