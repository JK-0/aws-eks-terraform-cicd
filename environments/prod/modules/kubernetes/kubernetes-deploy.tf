resource "helm_release" "cert-manager" {
  name             = "cert-manager"
  repository       = "https://charts.jetstack.io"
  chart            = "cert-manager"
  create_namespace = true
  namespace        = "cert-manager"
  version          = "v1.16.1"


  set {
    name  = "crds.enabled"
    value = true
  }

}




resource "helm_release" "nginx_ingress" {
  name       = "nginx-ingress-controller"

  repository       = "https://charts.bitnami.com/bitnami"
  chart            = "nginx-ingress-controller"
  create_namespace = true
  namespace        = "nginx-ingress"
  

}


resource "helm_release" "csi_secrets_store" {
  name       = "csi-secrets-store"

  repository = "https://kubernetes-sigs.github.io/secrets-store-csi-driver/charts"
  chart      = "secrets-store-csi-driver"
  namespace  = "kube-system"

}


resource "helm_release" "aws_secrets_manager" {
  depends_on = [ helm_release.csi_secrets_store ]
  name       = "secrets-provider-aws"

  repository = "https://aws.github.io/secrets-store-csi-driver-provider-aws"
  chart      = "secrets-store-csi-driver-provider-aws"
  namespace  = "kube-system"

}

resource "helm_release" "datadog" {
  name       = "datadog"
  namespace  = "datadog"
  repository = "https://helm.datadoghq.com"
  chart      = "datadog"

  create_namespace = true

  values = [
    <<EOF
datadog:

  clusterName: ""${var.cluster_name}"

  # API Key for Datadog
  apiKeyExistingSecret: "${var.datadog_api_key}"  # Ensure this is set to your secret holding the API key

  # Site configuration (ensure correct Datadog region, e.g., us5 for US)
  site: "datadoghq.com"  # Use "datadoghq.eu" for the EU site if required

  # Enable container logs collection
  logs:
    enabled: true  # Enable log collection
    containerCollectAll: true  # Collect logs from all containers in your cluster

  # Customize container log collection options
  logProcessingRules:
    - type: "exclude_at_match"
      name: "exclude_error_logs"
      pattern: "ERROR"

  # Enable other agent features (optional, depending on your needs)
  apm:
    enabled: true  # Enable Application Performance Monitoring
  process:
    enabled: true  # Enable process monitoring
  kubeStateMetrics:
    enabled: true  # Enable Kubernetes state metrics collection

  # Set resource requests and limits for the Datadog agent pods
  agent:
    resources:
      requests:
        memory: "256Mi"
        cpu: "250m"
      limits:
        memory: "512Mi"
        cpu: "500m"
    replicas: 1
  
  clusterAgent:
    enabled: true
    replicas: 1 

  # Set the number of replicas for the Datadog agent
  # agent:
      # For testing, you can scale it to 1

  # Enable or disable specific integrations (optional)
  # integrations:
  #   docker:
  #     enabled: true  # Enable Docker-specific monitoring and logging
EOF
  ]
}


resource "kubernetes_namespace" "prod" {
  metadata {
    annotations = {
      name = "prod"
    }

    name = "prod"
  }
}


resource "kubernetes_service_account" "aws-sa-mi" {
  depends_on = [kubernetes_namespace.prod]
  metadata {
    name = "aws-sa-mi"
    annotations = {
      "eks.amazonaws.com/role-arn" = var.mi_role_arn
    }
    namespace = "prod"
  }
}

