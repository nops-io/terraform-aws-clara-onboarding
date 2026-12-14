locals {
  # Vendored from Clara's CloudFormation templates. Do not edit the templates here.
  template_file = var.permission_mode == "full" ? "nops-sa-child-role.yaml" : "nops-sa-child-role-minimal.yaml"
}

# region: a null stack_set_region keeps the StackSet in the provider's region, as before
# that input existed.
resource "aws_cloudformation_stack_set" "child" {
  name             = var.stack_set_name
  description      = "Clara Savings Analysis child read role (${var.permission_mode})"
  region           = var.stack_set_region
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
  # Where the instances deploy: stack_set_region, or us-east-1 as before. This resource's own
  # `region` argument is deprecated in favour of stack_set_instance_region and conflicts with it.
  # The provider's refresh sets both from the same value, so a 0.1.1 state already holds this one.
  stack_set_instance_region = coalesce(var.stack_set_region, "us-east-1")

  deployment_targets {
    organizational_unit_ids = var.organizational_unit_ids
  }
}
