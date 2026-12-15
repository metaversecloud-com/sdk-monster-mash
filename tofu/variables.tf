variable "app_name" {
  description = "Repository name. Used for tags and for the STS session name on every assumed role."
  type        = string
  default     = "sdk-monster-mash"
}

variable "region" {
  type    = string
  default = "us-east-1"
}

variable "accounts" {
  description = <<-EOT
    AWS accounts this app is deployed into. The KEYS are fixed: providers.tf
    declares one aliased provider per key and Terraform cannot build provider
    configurations dynamically, so adding an account means adding a provider
    block and the resources that use it, not just an entry here.
  EOT
  type = object({
    dev         = string
    topia_prod  = string
    stride_prod = string
    sspace_prod = string
  })
  default = {
    dev         = "368076259134"
    topia_prod  = "471112828260"
    stride_prod = "637423291416"
    sspace_prod = "637423330669"
  }
}

variable "services" {
  description = <<-EOT
    The app's services that use S3, keyed by ECS service key
    ("<service_name><instance index>", as infra-terraform's ecs module builds
    it). For each one:
      bucket        S3 bucket the service reads and writes (its S3_BUCKET).
      prod_accounts The prod accounts the service runs in. Each gets this
                    workspace's own bucket policy there, attached to an IRSA
                    role once the account has an EKS cluster. The bucket
                    policy also lets that account's ECS task role
                    "<tenant>-prod-<service>-task" in while it exists.
      cors_methods  Methods the browser may use on the bucket.
      cors_max_age  Seconds a browser may cache the CORS preflight (unset: none).
      public_list   Let anyone list the bucket (anonymous ListBucket). Off by
                    default; only set it to keep what an old bucket allowed.
      ecs_service   SDK ECS service name, when it differs from the key. Names
                    the "<tenant>-prod-<ecs_service>-task" roles that the
                    bucket policy lets in.
  EOT
  type = map(object({
    bucket        = string
    prod_accounts = set(string)
    cors_methods  = optional(list(string), ["GET"])
    cors_max_age  = optional(number)
    public_list   = optional(bool, false)
    ecs_service   = optional(string)
  }))
  default = {
    monstermash0 = {
      bucket        = "sdk-monster-mash"
      prod_accounts = ["topia_prod", "stride_prod", "sspace_prod"]
      cors_methods  = ["GET", "HEAD", "PUT"]
      cors_max_age  = 3000
      ecs_service   = "mmash0"
    }
  }

  validation {
    condition = alltrue(flatten([
      for s in var.services : [for a in s.prod_accounts : contains(["topia_prod", "stride_prod", "sspace_prod"], a)]
    ]))
    error_message = "prod_accounts entries must be topia_prod, stride_prod or sspace_prod."
  }
}

variable "create_buckets" {
  description = <<-EOT
    Manage the buckets in topia-sdk-prod. True here: this workspace created
    the bucket in topia-sdk-prod itself (s3_moves.tf keeps it in place).
  EOT
  type        = bool
  default     = true
}

variable "eks_dev" {
  description = <<-EOT
    Dev EKS cluster and the namespace the app pods run in. Each service's pod
    runs as "<service>-sa" (sdk-gitops service template) and must carry the
    eks.amazonaws.com/role-arn annotation from the dev_irsa_role_arns output.
  EOT
  type = object({
    cluster_name = string
    namespace    = string
  })
  default = {
    cluster_name = "Topia-dev-SDK-Apps"
    namespace    = "sdk-apps-dev"
  }
}

variable "eks_prod" {
  description = <<-EOT
    EKS cluster per prod account and the namespace the app pods run in, or
    null while the account has none. IRSA roles are created only where a
    cluster is set; the bucket policy already lets their future ARNs in, so
    adding a cluster later needs no bucket change.
  EOT
  type = object({
    topia_prod  = optional(object({ cluster_name = string, namespace = string }))
    stride_prod = optional(object({ cluster_name = string, namespace = string }))
    sspace_prod = optional(object({ cluster_name = string, namespace = string }))
  })
  default = {
    topia_prod = { cluster_name = "topia-prod-sdk", namespace = "sdk-apps-prod" }
  }
}



variable "developer_role_arns" {
  description = "Human/CI roles allowed to seed objects by hand, as the old bucket policies granted. Empty to drop the grant."
  type        = list(string)
  default     = ["arn:aws:iam::368076259134:role/DevS3Access"]
}

variable "legacy_principal_arns" {
  description = <<-EOT
    ECS-era roles (legacy.tf) that pods still assume until their
    ServiceAccounts point at the roles created by iam.tf.
    Only the dev ones need a bucket-policy grant: the topia-prod-sdk ones are
    in the bucket's own account. Empty this once the ServiceAccounts move.
  EOT
  type        = list(string)
  default     = ["arn:aws:iam::368076259134:role/sdk-apps-dev-monstermash0-irsa"]
}
