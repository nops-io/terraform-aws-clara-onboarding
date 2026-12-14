# Changelog

## 0.2.0 (Unreleased)

ENHANCEMENTS:

- `use_existing_legacy_cur` and `use_existing_cur2`: use a Legacy CUR or CUR 2.0 export that already delivers to `cur_bucket_name`.
  The module creates nothing for it. An existing Legacy CUR name is in the `cur_report_name` output and `registration`;
  an existing CUR 2.0 export name is in `registration` only.
- The plan checks an existing Legacy CUR: hourly granularity, resource IDs, delivery to `cur_bucket_name` and `cur_s3_prefix`,
  and `us-east-1`. There is no plan-time check for an existing CUR 2.0 export.
- The integration role is created after the CUR bucket and exports, so a bucket or export failure stops the apply before the role exists.

BUG FIXES:

- `stack_set_region` moves only the stack instances. The StackSets stay in the default provider's region (commit `6ab6035`).

DEPRECATIONS:

- `enable_child_roles`: Deprecated: Clara's Terraform setup onboards the payer account only. Kept for existing configurations; it will be removed in 1.0.

## 0.1.1

ENHANCEMENTS:

- `stack_set_region`: one input that sets the region the Savings Analysis and Commitment Management child role stack
  instances deploy to, for organizations whose policies only allow some regions. The StackSets stay in the default
  provider's region. Unset keeps the 0.1.0 behaviour, so existing StackSets are not replaced.

## 0.1.0

FEATURES:

- Savings Analysis at the Minimum or Full Platform permission level: the integration role, its IAM policies, and the CUR bucket,
  Legacy CUR export and optional CUR 2.0 export in `us-east-1`. An existing CUR bucket can be used instead of a new one.
- Optional Savings Analysis child roles in member accounts, deployed with CloudFormation StackSets.
- Optional Commitment Management roles, including the ShareSave role in a dedicated child account.
- `modules/registration`: registers the payer account with Clara through the `nops-io/clara` provider.
