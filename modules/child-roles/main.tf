locals {
  # Vendored from Clara's CloudFormation templates. Do not edit the templates here.
  template_file = var.permission_mode == "full" ? "nops-sa-child-role.yaml" : "nops-sa-child-role-minimal.yaml"
}

resource "aws_cloudformation_stack_set" "child" {
  name             = var.stack_set_name
  description      = "Clara Savings Analysis child read role (${var.permission_mode})"
  permission_model = "SERVICE_MANAGED"
  call_as          = "SELF"
  capabilities     = ["CAPABILITY_NAMED_IAM"]
  template_body    = file("${path.module}/templates/${local.template_file}")

  parameters = {
    PayerRoleArn = var.payer_role_arn
  }

  auto_deployment {
    enabled                          = true
    retain_stacks_on_account_removal = true
  }

  tags = var.tags
}

resource "aws_cloudformation_stack_set_instance" "child" {
  stack_set_name = aws_cloudformation_stack_set.child.name
  # Only the instances move. The StackSet stays in the provider's region: this resource has no
  # per-resource region override, so its API calls always use the provider's region.
  stack_set_instance_region = coalesce(var.stack_set_region, "us-east-1")

  deployment_targets {
    organizational_unit_ids = var.organizational_unit_ids
  }
}
