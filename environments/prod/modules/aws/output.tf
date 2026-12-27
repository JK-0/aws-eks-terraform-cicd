output "cluster_endpoint" {
  value = aws_eks_cluster.main_cluster.endpoint
}


output "cluster_auth_token" {
  value = data.aws_eks_cluster_auth.eks_cluster_auth.token
}

output "cluster_ca_data" {
  depends_on = [aws_eks_cluster.main_cluster]
  value      = aws_eks_cluster.main_cluster.certificate_authority[0].data
}

output "mi_role_arn" {
  value = aws_iam_role.eks_mi_role.arn
}