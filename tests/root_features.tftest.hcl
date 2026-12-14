mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "111111111111"
    }
  }
}

mock_provider "aws" {
  alias = "us_east_1"

  mock_data "aws_s3_bucket" {
    defaults = {
      region = "us-east-1"
    }
  }
}

mock_provider "aws" {
  alias = "sharesave"

  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "222222222222"
    }
  }
}

mock_provider "random" {}

mock_provider "time" {}

variables {
  client_id       = "42"
  cur_bucket_name = "nops-test-cur-bucket"
}

run "savings_analysis_only" {
  command = plan

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
    aws.sharesave = aws.sharesave
  }

  assert {
    condition     = length(module.savings_analysis) == 1 && length(module.child_roles) == 0 && length(module.commitment_management) == 0
    error_message = "Savings Analysis alone must create only the payer module."
  }

  assert {
    condition     = output.role_name == "nops-integration-role-42"
    error_message = "Role name must follow the client id."
  }
}

run "savings_analysis_with_child_roles" {
  command = plan

  variables {
    enable_child_roles      = true
    permission_mode         = "full"
    organizational_unit_ids = ["r-abcd"]
  }

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
    aws.sharesave = aws.sharesave
  }

  assert {
    condition     = length(module.child_roles) == 1
    error_message = "Child roles must be created when enabled."
  }

  assert {
    condition     = output.child_role_name == "nops-sa-child-role"
    error_message = "Full mode must use the Full child role."
  }
}

run "commitment_management_with_savings_analysis" {
  command = plan

  variables {
    enable_commitment_management = true
    organizational_unit_ids      = ["r-abcd"]
  }

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
    aws.sharesave = aws.sharesave
  }

  assert {
    condition     = length(module.commitment_management) == 1
    error_message = "Commitment Management must be created when enabled."
  }

}

run "commitment_management_without_savings_analysis_refused" {
  command = plan

  variables {
    enable_savings_analysis      = false
    enable_commitment_management = true
    organizational_unit_ids      = ["r-abcd"]
  }

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
    aws.sharesave = aws.sharesave
  }

  expect_failures = [terraform_data.feature_guard]
}

run "commitment_management_without_targets_refused" {
  command = plan

  variables {
    enable_commitment_management = true
    organizational_unit_ids      = []
  }

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
    aws.sharesave = aws.sharesave
  }

  expect_failures = [terraform_data.feature_guard]
}

run "child_roles_without_savings_analysis_refused" {
  command = plan

  variables {
    enable_savings_analysis = false
    enable_child_roles      = true
    organizational_unit_ids = ["r-abcd"]
  }

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
    aws.sharesave = aws.sharesave
  }

  expect_failures = [terraform_data.feature_guard]
}

run "nothing_enabled_refused" {
  command = plan

  variables {
    enable_savings_analysis = false
    enable_child_roles      = false
  }

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
    aws.sharesave = aws.sharesave
  }

  expect_failures = [terraform_data.feature_guard]
}

run "child_roles_without_targets_refused" {
  command = plan

  variables {
    enable_child_roles      = true
    organizational_unit_ids = []
  }

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
    aws.sharesave = aws.sharesave
  }

  expect_failures = [terraform_data.feature_guard]
}

run "external_ids_generated_when_not_supplied" {
  command = plan

  variables {
    enable_commitment_management = true
    organizational_unit_ids      = ["r-abcd"]
  }

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
    aws.sharesave = aws.sharesave
  }

  assert {
    condition     = length(random_uuid.external_id) == 1 && length(random_uuid.commitment_external_id) == 1 && length(random_uuid.sharesave_external_id) == 1
    error_message = "Three ExternalIds must be generated when none are supplied."
  }
}

run "external_ids_supplied_are_used" {
  command = plan

  variables {
    external_id                  = "11111111-2222-3333-4444-555555555555"
    commitment_external_id       = "22222222-2222-3333-4444-555555555555"
    sharesave_external_id        = "33333333-2222-3333-4444-555555555555"
    enable_commitment_management = true
    organizational_unit_ids      = ["r-abcd"]
  }

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
    aws.sharesave = aws.sharesave
  }

  assert {
    condition     = length(random_uuid.external_id) == 0 && length(random_uuid.commitment_external_id) == 0 && length(random_uuid.sharesave_external_id) == 0
    error_message = "No ExternalIds are generated when the caller supplies them."
  }
}

run "wizard_cur_settings_are_passed_through" {
  command = plan

  variables {
    create_cur2      = true
    cur_report_name  = "wizard_report"
    cur_s3_prefix    = "wizard-prefix"
    cur2_export_name = "wizard_cur2"
    cur2_s3_prefix   = "wizard-cur2"
  }

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
    aws.sharesave = aws.sharesave
  }

  assert {
    condition = (
      output.registration.cur_report_name == "wizard_report" &&
      output.registration.cur_s3_prefix == "wizard-prefix" &&
      output.registration.cur2_export_name == "wizard_cur2" &&
      output.registration.cur2_s3_prefix == "wizard-cur2"
    )
    error_message = "Every CUR setting the wizard can edit must reach the module and the registration output."
  }
}

run "defaults_match_the_wizard_suggestions" {
  command = plan

  variables {
    create_cur2 = true
  }

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
    aws.sharesave = aws.sharesave
  }

  assert {
    condition = (
      output.registration.cur_report_name == "nops_cur_42_hourly" &&
      output.registration.cur_s3_prefix == "nops-cur" &&
      output.registration.cur2_export_name == "nops_cur2_42_hourly" &&
      output.registration.cur2_s3_prefix == "nops-cur2"
    )
    error_message = "Defaults must equal the wizard's suggested names and prefixes."
  }
}

run "rejects_prefix_with_invalid_characters" {
  command = plan

  variables {
    cur_s3_prefix = "bad prefix!"
  }

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
    aws.sharesave = aws.sharesave
  }

  expect_failures = [var.cur_s3_prefix]
}

run "existing_cur_bucket_is_passed_through" {
  command = plan

  variables {
    create_cur_bucket = false
  }

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
    aws.sharesave = aws.sharesave
  }

  assert {
    condition     = output.cur_bucket_name == "nops-test-cur-bucket"
    error_message = "An existing CUR bucket must be used as the delivery bucket."
  }
}

run "sharesave_console_role_is_passed_through" {
  command = plan

  variables {
    enable_commitment_management = true
    organizational_unit_ids      = ["r-abcd"]
    sharesave_template           = "single"
    console_access_account_id    = "123456789012"
  }

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
    aws.sharesave = aws.sharesave
  }

  assert {
    condition     = module.commitment_management[0].sharesave_console_role_arn == null
    error_message = "Single ShareSave mode must not expose a console role."
  }
}


run "stack_set_region_with_child_roles" {
  command = plan

  variables {
    enable_child_roles      = true
    permission_mode         = "minimal"
    organizational_unit_ids = ["r-abcd"]
    stack_set_region        = "eu-west-1"
  }

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
    aws.sharesave = aws.sharesave
  }

  assert {
    condition     = length(module.child_roles) == 1
    error_message = "Child roles must still be created with a stack_set_region."
  }
}

run "rejects_an_invalid_stack_set_region" {
  command = plan

  variables {
    stack_set_region = "Europe"
  }

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
    aws.sharesave = aws.sharesave
  }

  expect_failures = [var.stack_set_region]
}

run "root_passes_existing_export_names_to_registration" {
  command = plan

  variables {
    create_cur_bucket       = false
    create_legacy_cur       = false
    use_existing_legacy_cur = true
    cur_report_name         = "acme_cur"
    cur_s3_prefix           = "billing"
    create_cur2             = false
    use_existing_cur2       = true
    cur2_export_name        = "acme_cur2"
    cur2_s3_prefix          = "billing2"
  }

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
    aws.sharesave = aws.sharesave
  }

  override_data {
    target = module.savings_analysis[0].data.aws_cur_report_definition.existing[0]
    values = {
      time_unit                  = "HOURLY"
      additional_schema_elements = ["RESOURCES"]
      s3_bucket                  = "nops-test-cur-bucket"
      s3_prefix                  = "billing"
      s3_region                  = "us-east-1"
    }
  }

  assert {
    condition = (
      nonsensitive(output.registration.cur_report_name) == "acme_cur" &&
      nonsensitive(output.registration.cur2_export_name) == "acme_cur2" &&
      nonsensitive(output.registration.cur2_s3_prefix) == "billing2" &&
      output.registration.cur2_export_arn == null
    )
    error_message = "Existing export names must reach the registration output."
  }
}

run "root_accepts_an_empty_prefix_for_existing_exports" {
  command = plan

  variables {
    create_cur_bucket       = false
    create_legacy_cur       = false
    use_existing_legacy_cur = true
    cur_report_name         = "acme_cur"
    cur_s3_prefix           = ""
    create_cur2             = false
    use_existing_cur2       = true
    cur2_export_name        = "acme_cur2"
    cur2_s3_prefix          = ""
  }

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
    aws.sharesave = aws.sharesave
  }

  override_data {
    target = module.savings_analysis[0].data.aws_cur_report_definition.existing[0]
    values = {
      time_unit                  = "HOURLY"
      additional_schema_elements = ["RESOURCES"]
      s3_bucket                  = "nops-test-cur-bucket"
      s3_prefix                  = ""
      s3_region                  = "us-east-1"
    }
  }

  assert {
    condition = (
      nonsensitive(output.registration.cur_s3_prefix) == "" &&
      nonsensitive(output.registration.cur2_s3_prefix) == ""
    )
    error_message = "An empty prefix for an existing export must reach the registration output."
  }
}
