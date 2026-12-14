# Changelog

## 0.2.0 (Unreleased)

ENHANCEMENTS:

- `use_existing_legacy_cur` and `use_existing_cur2`: use a Legacy CUR or CUR 2.0 export that already delivers to `cur_bucket_name`.
  The module creates nothing for it. An existing Legacy CUR name is in the `cur_report_name` output and `registration`;
  an existing CUR 2.0 export name is in `registration` only.
- The plan checks an existing Legacy CUR: hourly granularity, resource IDs, delivery to `cur_bucket_name` and `cur_s3_prefix`,
  and `us-east-1`. There is no plan-time check for an existing CUR 2.0 export.
- `cur_s3_prefix` and `cur2_s3_prefix` can be empty for an existing export that writes to the bucket root.
  `use_existing_legacy_cur` and `use_existing_cur2` need `create_cur_bucket = false`.
- The integration role is created after the CUR bucket and exports, so a bucket or export failure stops the apply before the role exists.

BUG FIXES:

- The child role stack instances (Savings Analysis and Commitment Management) set `stack_set_instance_region` instead of
  the `region` argument of `aws_cloudformation_stack_set_instance`, which AWS provider 6.x deprecates. They deploy to the
  same region as in 0.1.1, and the StackSets keep `region = stack_set_region`.

DEPRECATIONS:

- `enable_child_roles`: Deprecated: Clara's Terraform setup onboards the payer account only. Kept for existing configurations; it will be removed in 1.0.

## 0.1.1

ENHANCEMENTS:

- `stack_set_region`: one input that moves the Savings Analysis and Commitment Management child role StackSets, and the
  member-account stacks they deploy, to another region, for organizations whose policies only allow some regions. Unset
  keeps the 0.1.0 behaviour, so existing StackSets are not replaced.

## 0.1.0

FEATURES:

- Savings Analysis at the Minimum or Full Platform permission level: the integration role, its IAM policies, and the CUR bucket,
  Legacy CUR export and optional CUR 2.0 export in `us-east-1`. An existing CUR bucket can be used instead of a new one.
- Optional Savings Analysis child roles in member accounts, deployed with CloudFormation StackSets.
- Optional Commitment Management roles, including the ShareSave role in a dedicated child account.
- `modules/registration`: registers the payer account with Clara through the `nops-io/clara` provider.
