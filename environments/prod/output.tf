output "load_balancer" {
  value = data.kubernetes_service.load_balancer.status[0].load_balancer[0].ingress[0]

}
