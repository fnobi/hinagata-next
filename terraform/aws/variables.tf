variable "region" {
  description = "AWS region of the deploy target. Keep in sync with the GitHub Actions variable AWS_REGION."
  type        = string
  default     = "ap-northeast-1"
}

variable "bucket_name" {
  description = "Name of the existing S3 bucket to deploy to. Keep in sync with the GitHub Actions variable AWS_S3_BUCKET."
  type        = string
  default     = "sample-s3-bucket"
}

variable "github_repository" {
  description = "GitHub repository allowed to assume the deploy role, in \"owner/repo\" form."
  type        = string
  default     = "fnobi/hinagata-next"

  validation {
    condition     = can(regex("^[^/*?]+/[^/*?]+$", var.github_repository))
    error_message = "github_repository must be in \"owner/repo\" form, without wildcards."
  }
}

variable "github_repository_ids" {
  description = "Numeric GitHub IDs of the repository and its owner. Required when the repository emits the immutable OIDC subject (repositories created on or after 2026-07-15). Leave null for the name-only subject."
  type = object({
    owner_id      = string
    repository_id = string
  })
  default = null
}

variable "github_environment" {
  description = "GitHub Environment allowed to assume the deploy role. Keep in sync with the job's environment in deploy_aws_s3.yml."
  type        = string
  default     = "development"
}

variable "role_name" {
  description = "Name of the IAM role used by GitHub Actions to deploy to S3."
  type        = string
  default     = "github-actions-s3-deploy"
}

variable "create_oidc_provider" {
  description = "Whether to create the GitHub OIDC provider. Only one can exist per AWS account, so set false if the account already has it."
  type        = bool
  default     = true
}
