output "role_arn" {
  description = "Set as the GitHub Actions variable AWS_ROLE_ARN."
  value       = aws_iam_role.github_actions_deploy.arn
}
