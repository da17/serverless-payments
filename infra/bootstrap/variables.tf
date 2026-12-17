variable "region" {
  description = "The one AWS region this project uses."
  type        = string
  default     = "eu-west-2"
}

variable "github_owner" {
  description = "Your GitHub user name, exactly as it appears in the repo URL."
  type        = string
}

variable "github_repo" {
  description = "The repository name."
  type        = string
  default     = "serverless-payments"
}

# GitHub repos created after 15 July 2026 put numeric IDs in the OIDC subject:
#   repo:OWNER@OWNER_ID/REPO@REPO_ID:...
# Get both from the container:
#   gh api repos/OWNER/REPO --jq '.owner.id, .id'
variable "github_owner_id" {
  description = "Numeric ID of the repo owner (first number printed by the gh api command)."
  type        = string

  validation {
    condition     = can(regex("^[0-9]+$", var.github_owner_id))
    error_message = "github_owner_id must be the numeric ID, for example 12345678."
  }
}

variable "github_repo_id" {
  description = "Numeric ID of the repository (second number printed by the gh api command)."
  type        = string

  validation {
    condition     = can(regex("^[0-9]+$", var.github_repo_id))
    error_message = "github_repo_id must be the numeric ID, for example 987654321."
  }
}

variable "environments" {
  description = "One deploy role is created per environment."
  type        = list(string)
  default     = ["dev", "staging", "prod"]
}
