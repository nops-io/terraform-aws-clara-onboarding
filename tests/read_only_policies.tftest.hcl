# The Savings Analysis onboarding policies must be read-only, the same rule Clara
# enforces on its CloudFormation templates. See tests/modules/read_only_policies.

run "onboarding_policies_are_read_only" {
  command = plan

  module {
    source = "./tests/modules/read_only_policies"
  }

  assert {
    condition     = length(output.violations) == 0
    error_message = "Onboarding policies must be read-only. Found: ${join("; ", output.violations)}"
  }

  # The payer policies, plus the child roles' allow policy and three deny policies
  # (full) and one allow policy (minimal).
  assert {
    condition = alltrue([for label in [
      "modules/savings-analysis/policies/minimum-platform.json",
      "modules/savings-analysis/policies/full-platform.json",
      "modules/child-roles/templates/nops-sa-child-role.yaml NopsSAChildExtrasPolicy",
      "modules/child-roles/templates/nops-sa-child-role-minimal.yaml NopsSAMinimalChildPolicy",
    ] : contains(output.documents_checked, label)])
    error_message = "The check must read the Minimum and Full Platform policies, payer and child. Checked: ${join(", ", output.documents_checked)}"
  }
}

# The rule catches each kind of write, so a broken check can't pass silently.
run "rule_flags_writes" {
  command = plan

  module {
    source = "./tests/modules/read_only_policies"
  }

  variables {
    include_module_policies = false
    extra_documents = {
      write = jsonencode({
        Version = "2012-10-17"
        Statement = [{
          Effect   = "Allow"
          Action   = ["ec2:DescribeVolumes", "ec2:DeleteVolume", "cost-optimization-hub:*", "*"]
          Resource = "*"
        }]
      })
      not_action = jsonencode({
        Version   = "2012-10-17"
        Statement = [{ Effect = "Allow", NotAction = "iam:*", Resource = "*" }]
      })
      assume_any_role = jsonencode({
        Version   = "2012-10-17"
        Statement = [{ Effect = "Allow", Action = "sts:AssumeRole", Resource = ["arn:aws:iam::*:role/nops-sa-child-role", "*"] }]
      })
      allowed = jsonencode({
        Version = "2012-10-17"
        Statement = [
          { Effect = "Allow", Action = ["apigateway:GET", "ce:CreateAnomalyMonitor", "s3:GetObject", "ec2:Describe*"], Resource = "*" },
          { Effect = "Allow", Action = "sts:AssumeRole", Resource = "arn:aws:iam::*:role/nops-sa-child-role-minimal" },
          { Effect = "Deny", Action = "ec2:DeleteVolume", Resource = "*" },
        ]
      })
    }
  }

  assert {
    condition = toset(output.violations) == toset([
      "write: allows ec2:DeleteVolume",
      "write: allows cost-optimization-hub:*",
      "write: allows *",
      "not_action: an Allow with NotAction grants every action it doesn't list",
      "assume_any_role: allows sts:AssumeRole",
    ])
    error_message = "The rule must flag exactly the writes. Got: ${join("; ", output.violations)}"
  }
}
