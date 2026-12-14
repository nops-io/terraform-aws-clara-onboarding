# Changelog

## 0.1.1 (Unreleased)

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
