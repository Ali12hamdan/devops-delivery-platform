mock_provider "github" {}
run "access_matrix" {
  command = plan
  variables {
    organization = "example-sandbox"
    memberships  = { example = { team = "clock-dev" } }
  }
  assert {
    condition     = length(github_branch_protection.default) == 2 && length(github_team_repository.grant) == 4 && github_team_repository.grant["clock-sandbox-infra/clock-dev"].permission == "pull" && github_team_membership.member["example"].role == "member"
    error_message = "Check access.csv and default team roles."
  }
}
