# tofu/

AWS resources this app owns, applied by **Terrakube** (workspace
`sdk-monster-mash`, folder `tofu`, OpenTofu). Same layout as sdk-toycoon's `tofu/`,
extended to a map of services because one repo can run several.

Until now these lived in `infra-terraform`: the buckets in the `s3_buckets`
variable of whichever account's workspace held them, the bucket policies
(`PL-*Bucket_policy`) in each account's `iam_policies` variable, and the IRSA
roles in `aws/iam_sdk_apps_irsa.tf`.

## What it creates

| Where | What |
| --- | --- |
| topia-sdk-prod `471112828260` | S3 bucket `sdk-monster-mash` |
| every prod account (Topia, Stride, SchoolSpace) | policy `sdk-monster-mash-monstermash0-prod-bucket`; IRSA role `sdk-monster-mash-monstermash0-prod-irsa` where the account has a cluster (only topia-prod-sdk today) |
| dev / infra-sandbox `368076259134` | IRSA role `sdk-monster-mash-monstermash0-dev-irsa` + policy `sdk-monster-mash-monstermash0-dev-bucket` |
| `legacy.tf` | the ECS-era grants and roles, unchanged until the ServiceAccounts move and SDK ECS is gone (EXP-556) |

Every bucket lives in **topia-sdk-prod** (`471112828260`). Every role and
policy here uses this workspace's own names
(`<repo>-<svc>-<env>-irsa`, `<repo>-<svc>-<env>-bucket`), never the ones
infra-terraform created for the same apps: the ECS task roles,
`PL-*Bucket_policy` and `sdk-apps-<env>-<svc>-irsa`. The two sets overlap
until the ServiceAccounts move to these roles and SDK ECS is retired, so
removing infra-terraform's set later breaks nothing here.

Every prod account the app runs in (Topia, Stride, SchoolSpace) gets the same
set from `modules/prod-account`: a `<repo>-<svc>-prod-bucket` policy, attached
to a `<repo>-<svc>-prod-irsa` role once the account has an EKS cluster
(`eks_prod`). Only topia-prod-sdk exists today.

SDK ECS is not touched. Its task roles keep `PL-*Bucket_policy` from
infra-terraform and are let in by the bucket policy, so this applies the same
whether a service still runs on ECS or has already left it.

Cross-account access needs a grant on both sides: an identity policy on the
principal *and* the bucket policy's `CrossAccountReadWrite` statement. The
bucket policy names the Stride and SchoolSpace task roles and IRSA roles
(the latter before they exist), the dev IRSA roles (new and legacy) and the
developer role by `aws:PrincipalArn`, so a role that does not exist yet, or
is later deleted, does not invalidate it.

## How four accounts work from one workspace

Terrakube issues one web-identity JWT per job, and every account's
`terrakube-role` trusts `organization:topia-mgmt:workspace:*`. `providers.tf`
declares one aliased provider per account and only overrides `role_arn`.

## Running it

Actions → **Tofu (plan / apply / destroy)**. A merge to `main` that touches
`tofu/` applies. The workflow calls the Terrakube API and waits; it never runs
tofu on the runner. It needs the org secret `TERRAKUBE_TOKEN`, and the
workspace must be listed in Doppler's `TERRAKUBE_WORKSPACES_VCS` with
`"aws_dynamic_credentials": true`.
