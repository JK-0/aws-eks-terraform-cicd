data "aws_iam_policy_document" "assume_role" {
  statement {
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["eks.amazonaws.com"]
    }
    actions = ["sts:AssumeRole"]
  }
}


data "aws_iam_policy_document" "sg_handler" {
  version = "2012-10-17"
  statement {
    effect = "Allow"
    actions = [
      "ec2:CreateSecurityGroup",
      "ec2:DeleteSecurityGroup",
      "ec2:DescribeSecurityGroups",
      "ec2:Describe"
    ]
    resources = ["*"]
  }
}
resource "aws_iam_policy" "eks_cluster_iam_role_sg" {
  name        = "${var.app_name}-eks-cluster-iam-role-sg"
  description = "Policy to manage security groups for EKS cluster"
  policy      = data.aws_iam_policy_document.sg_handler.json
}

resource "aws_iam_role" "eks_cluster_iam_role" {
  name               = "${var.app_name}-eks-cluster-iam-role"
  assume_role_policy = data.aws_iam_policy_document.assume_role.json
}

resource "aws_iam_role_policy_attachment" "amazoneksclusterpolicy" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
  role       = aws_iam_role.eks_cluster_iam_role.name
}
resource "aws_iam_role_policy_attachment" "name" {
  policy_arn = aws_iam_policy.eks_cluster_iam_role_sg.arn
  role       = aws_iam_role.eks_cluster_iam_role.name  
}



resource "aws_iam_role" "eks_nodegroup_iam_role" {
  name = "${var.app_name}-eks-nodegroup-iam-role"
  assume_role_policy = jsonencode({
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
    }]
    Version = "2012-10-17"
  })
}

resource "aws_iam_role_policy_attachment" "amazoneksnodegrouppolicy" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
  role       = aws_iam_role.eks_nodegroup_iam_role.name
}

resource "aws_iam_role_policy_attachment" "amazonekscnipolicy" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
  role       = aws_iam_role.eks_nodegroup_iam_role.name
}

resource "aws_iam_role_policy_attachment" "amazonec2containerregistryreadonly" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
  role       = aws_iam_role.eks_nodegroup_iam_role.name

}


resource "aws_eks_cluster" "main_cluster" {
  depends_on = [aws_iam_role.eks_cluster_iam_role, aws_iam_role_policy_attachment.amazoneksclusterpolicy]
  name       = "${var.app_name}-cluster"
  vpc_config {
    subnet_ids = [
      aws_subnet.eks_private_subnet_1.id,
      aws_subnet.eks_private_subnet_2.id,
      aws_subnet.eks_private_subnet_3.id
    ]
  }
  role_arn = aws_iam_role.eks_cluster_iam_role.arn

  version = "1.31"
  access_config {
    authentication_mode                         = "API"
    bootstrap_cluster_creator_admin_permissions = true
  }


}



resource "aws_eks_node_group" "node_group" {
  cluster_name    = aws_eks_cluster.main_cluster.name
  node_group_name = "t${var.app_name}-node-group"
  node_role_arn   = aws_iam_role.eks_nodegroup_iam_role.arn
  subnet_ids = [
    aws_subnet.eks_private_subnet_1.id,
    aws_subnet.eks_private_subnet_2.id,
    aws_subnet.eks_private_subnet_3.id
  ]
  disk_size = 30
  scaling_config {
    desired_size = var.default_nodegroup_desire_node_count
    max_size     = var.default_nodegroup_max_node_count
    min_size     = var.default_nodegroup_min_node_count
  }
  instance_types = [var.default_node_size]
  capacity_type  = "ON_DEMAND"
  version        = aws_eks_cluster.main_cluster.version

}


resource "aws_eks_addon" "coredns" {
  depends_on                  = [aws_eks_node_group.node_group]
  cluster_name                = aws_eks_cluster.main_cluster.name
  addon_name                  = "coredns"
  addon_version               = "v1.11.3-eksbuild.2"
  resolve_conflicts_on_update = "OVERWRITE"
}

resource "aws_eks_addon" "amazonvpccni" {
  depends_on                  = [aws_eks_node_group.node_group]
  cluster_name                = aws_eks_cluster.main_cluster.name
  addon_name                  = "vpc-cni"
  addon_version               = "v1.18.3-eksbuild.2"
  resolve_conflicts_on_update = "OVERWRITE"
}

resource "aws_eks_addon" "amazonekspodidentityagent" {
  depends_on                  = [aws_eks_node_group.node_group]
  cluster_name                = aws_eks_cluster.main_cluster.name
  addon_name                  = "eks-pod-identity-agent"
  addon_version               = "v1.3.2-eksbuild.2"
  resolve_conflicts_on_update = "OVERWRITE"

}

resource "aws_eks_addon" "kubeproxy" {
  depends_on                  = [aws_eks_node_group.node_group]
  cluster_name                = aws_eks_cluster.main_cluster.name
  addon_name                  = "kube-proxy"
  addon_version               = "v1.31.0-eksbuild.2"
  resolve_conflicts_on_update = "OVERWRITE"
}



resource "aws_iam_openid_connect_provider" "openid" {
  depends_on      = [aws_eks_cluster.main_cluster]
  url             = aws_eks_cluster.main_cluster.identity[0].oidc[0].issuer
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = ["cf23df2207d99a74fbe169e3eba035e633b65d94"]
}


resource "aws_iam_role" "eks_mi_role" {
  depends_on = [aws_iam_openid_connect_provider.openid]
  name       = "${var.app_name}-eks-managed-identity-role"
  assume_role_policy = jsonencode({
    Statement = [{
      "Effect" = "Allow",
      "Principal" = {
        "Federated" = "${aws_iam_openid_connect_provider.openid.arn}"
      },
      "Action" = "sts:AssumeRoleWithWebIdentity",
      "Condition" = {
        "StringEquals" = {
          "${aws_iam_openid_connect_provider.openid.url}:sub" = "system:serviceaccount:prod:aws-sa-mi",
          "${aws_iam_openid_connect_provider.openid.url}:aud" = "sts.amazonaws.com"
        }
      }
    }]
    Version = "2012-10-17"
  })
}


data "aws_iam_policy_document" "read_secret_policy_document" {
  statement {
    effect    = "Allow"
    actions   = ["secretmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
    resources = ["*"]
  }
}

resource "aws_iam_policy" "read_secret_policy" {
  name        = "secret-manager-reader-policy"
  description = "Policy to read secrets from secret manager"
  policy      = data.aws_iam_policy_document.read_secret_policy_document.json
}

resource "aws_iam_role_policy_attachment" "read_secret_policy_attachment" {

  policy_arn = aws_iam_policy.read_secret_policy.arn
  role       = aws_iam_role.eks_mi_role.name
}



data "aws_eks_cluster_auth" "eks_cluster_auth" {
  depends_on = [aws_eks_cluster.main_cluster]
  name       = aws_eks_cluster.main_cluster.name
}
