terraform {
  required_version = ">= 1.7"
  required_providers {
    github = {
      source  = "integrations/github"
      version = "~> 6.0"
    }
  }
}

variable "organization" {
  description = "Sandbox organization with support for private branch protection."
  type        = string
}
variable "memberships" {
  description = "Existing organization members, keyed by username."
  type = map(object({
    team = string
    role = optional(string, "member")
  }))
  default = {}
  validation {
    condition     = alltrue([for member in var.memberships : contains(["member", "maintainer"], member.role)])
    error_message = "Use member or maintainer for team roles."
  }
}

provider "github" {
  owner = var.organization
}

locals {
  teams  = { for row in csvdecode(file("${path.module}/teams.csv")) : row.name => row }
  grants = { for row in csvdecode(file("${path.module}/access.csv")) : "${row.repository}/${row.team}" => row }
  repos  = toset([for row in local.grants : row.repository])
}

resource "github_team" "team" {
  for_each    = local.teams
  name        = each.key
  description = each.value.description
  privacy     = "closed"
}

resource "github_team_membership" "member" {
  for_each = var.memberships
  team_id  = github_team.team[each.value.team].id
  username = each.key
  role     = each.value.role
}

resource "github_repository" "repo" {
  for_each   = local.repos
  name       = each.key
  visibility = "private"
  auto_init  = true
  has_issues = true
}

resource "github_branch_protection" "default" {
  for_each      = github_repository.repo
  repository_id = each.value.node_id
  pattern       = each.value.default_branch
  required_pull_request_reviews {
    required_approving_review_count = 1
    dismiss_stale_reviews           = true
  }
}

resource "github_team_repository" "grant" {
  for_each   = local.grants
  team_id    = github_team.team[each.value.team].id
  repository = github_repository.repo[each.value.repository].name
  permission = each.value.permission
}
