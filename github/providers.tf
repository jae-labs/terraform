variable "github_pat" {
  type        = string
  default     = null
  sensitive   = true
  description = "Optional GitHub personal access token override."
}

variable "GH_PAT" {
  type        = string
  default     = ""
  sensitive   = true
  description = "Compatibility input for the GitHub personal access token override."
}

provider "github" {
  owner = local.org
  token = try(coalesce(var.github_pat, var.GH_PAT), null)
}
