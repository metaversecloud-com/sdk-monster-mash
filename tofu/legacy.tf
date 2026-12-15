# ── ECS-era resources (legacy) ───────────────────────────────────────────────
#
# What this workspace created before the shared module: the
# "sdk-monster-mash-task-bucket" grant on the ECS task roles in each prod account
# and the dev IRSA role "sdk-apps-dev-monstermash0-irsa".
# Kept at their old addresses and unchanged, so the ECS tasks and the pods
# still using them keep working while the new set (iam.tf) takes over.
# Remove this file once the ServiceAccounts use the new roles and SDK ECS is
# gone from these accounts (EXP-556).

locals {
  legacy_ecs_task_roles = {
    topia_prod  = "topia-prod-mmash0-task"
    stride_prod = "stride-prod-mmash0-task"
    sspace_prod = "sspace-prod-mmash0-task"
  }
}

resource "aws_iam_policy" "topia_prod_task_bucket" {
  name        = "sdk-monster-mash-task-bucket"
  description = "Read/write access to sdk-monster-mash for the mmash0 ECS task"
  policy      = data.aws_iam_policy_document.bucket_rw["monstermash0"].json
}

resource "aws_iam_role_policy_attachment" "topia_prod_task_bucket" {
  role       = local.legacy_ecs_task_roles.topia_prod
  policy_arn = aws_iam_policy.topia_prod_task_bucket.arn
}

resource "aws_iam_policy" "stride_prod_task_bucket" {
  provider = aws.stride_prod

  name        = "sdk-monster-mash-task-bucket"
  description = "Read/write access to sdk-monster-mash for the mmash0 ECS task"
  policy      = data.aws_iam_policy_document.bucket_rw["monstermash0"].json
}

resource "aws_iam_role_policy_attachment" "stride_prod_task_bucket" {
  provider = aws.stride_prod

  role       = local.legacy_ecs_task_roles.stride_prod
  policy_arn = aws_iam_policy.stride_prod_task_bucket.arn
}

resource "aws_iam_policy" "sspace_prod_task_bucket" {
  provider = aws.sspace_prod

  name        = "sdk-monster-mash-task-bucket"
  description = "Read/write access to sdk-monster-mash for the mmash0 ECS task"
  policy      = data.aws_iam_policy_document.bucket_rw["monstermash0"].json
}

resource "aws_iam_role_policy_attachment" "sspace_prod_task_bucket" {
  provider = aws.sspace_prod

  role       = local.legacy_ecs_task_roles.sspace_prod
  policy_arn = aws_iam_policy.sspace_prod_task_bucket.arn
}

data "aws_iam_policy_document" "legacy_dev_irsa_assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [local.dev_oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.dev_oidc_host}:sub"
      values   = ["system:serviceaccount:sdk-apps-dev:monstermash0-sa"]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.dev_oidc_host}:aud"
      values   = ["sts.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "dev_irsa" {
  provider = aws.dev

  name               = "sdk-apps-dev-monstermash0-irsa"
  description        = "IRSA role for sdk-apps-dev/monstermash0-sa on Topia-dev-SDK-Apps"
  assume_role_policy = data.aws_iam_policy_document.legacy_dev_irsa_assume.json
}

resource "aws_iam_policy" "dev_irsa_bucket" {
  provider = aws.dev

  name        = "sdk-monster-mash-dev-bucket"
  description = "Read/write access to sdk-monster-mash for the dev pod"
  policy      = data.aws_iam_policy_document.bucket_rw["monstermash0"].json
}

resource "aws_iam_role_policy_attachment" "dev_irsa_bucket" {
  provider = aws.dev

  role       = aws_iam_role.dev_irsa.name
  policy_arn = aws_iam_policy.dev_irsa_bucket.arn
}
