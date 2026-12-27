module "aws_resources" {
  source                              = "./modules/aws"
  app_name                            = var.app_name
  default_node_size                   = var.default_node_size
  default_nodegroup_desire_node_count = var.default_nodegroup_desire_node_count
  default_nodegroup_max_node_count    = var.default_nodegroup_max_node_count
  default_nodegroup_min_node_count    = var.default_nodegroup_min_node_count
}


module "kubernetes" {
  depends_on      = [module.aws_resources]
  source          = "./modules/kubernetes"
  mi_role_arn     = module.aws_resources.mi_role_arn
  datadog_api_key = var.datadog_api_key
}


resource "kubernetes_manifest" "clusterissuer" {
  depends_on = [module.kubernetes]
  for_each   = fileset("${path.module}/kubernetes-manifests", "*.yaml")

  manifest = yamldecode(file("${path.module}/kubernetes-manifests/${each.key}"))
}

data "kubernetes_service" "load_balancer" {
  metadata {
    namespace = "nginx-ingress"
    name      = "nginx-ingress-controller"
  }
}


resource "local_file" "load_balancer_hostname" {
  depends_on = [data.kubernetes_service.load_balancer]
  content    = data.kubernetes_service.load_balancer.status[0].load_balancer[0].ingress[0].hostname
  filename   = "${path.module}/loadbalancer.txt"
}
