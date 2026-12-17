# Changelog

## 0.2.0 (Unreleased)

BREAKING CHANGES:

- The Savings Analysis permissions are read-only, matching Clara's CloudFormation templates. Applying this version replaces the
  `nOpsMinimumPlatformPermissions`, `nOpsFullPlatformPermissions` and `nOpsFullPlatformDenyList2` policy documents in place,
  and updates the `nops-sa-child-role` StackSet (deprecated child roles, `permission_mode = "full"`). Removed from the allow lists:
  - Minimum Platform: `bcm-data-exports:CreateExport`, `bcm-data-exports:UpdateExport`, `cur:PutReportDefinition`,
    `support:CreateCase`, and the unused reads `organizations:ListRoots` and `support:DescribeCases`.
  - Full Platform (payer and `nops-sa-child-role`): `bcm-data-exports:CreateExport`, `bcm-data-exports:UpdateExport`,
    `ce:UpdateCostAllocationTagsStatus`, `cur:DeleteReportDefinition`, `cur:PutReportDefinition`, `ec2:CreateSnapshot`,
    `ec2:CreateTags`, `ec2:DeleteVolume`, `events:CreateEventBus`, `organizations:InviteAccountToOrganization`,
    `rds:AddTagsToResource`, `servicequotas:RequestServiceQuotaIncrease`, `support:AddCommunicationToCase`,
    `support:CreateCase`, `support:ResolveCase` and `wellarchitected:*`. `cost-optimization-hub:*` is now
    `cost-optimization-hub:Get*` and `List*` (Cost Optimization Hub enrollment is no longer granted), and `pricing:*` is
    `pricing:Describe*`, `Get*` and `List*`.
  - The Full Platform deny list now also denies `wellarchitected:*`, `organizations:ListRoots` and `support:DescribeCases`,
    which `ReadOnlyAccess` grants. `workmail:GetMailUserDetails`, which is not a real action, is dropped from it.
  - The two writes Full Platform keeps are Cost Explorer settings that touch no resource: `ce:CreateAnomalyMonitor` and
    `ce:StartSavingsPlansPurchaseRecommendationGeneration`.

ENHANCEMENTS:

- `terraform test` fails if any Allow in the Minimum or Full Platform policies, payer or child, is not a read
  (`tests/read_only_policies.tftest.hcl`), and a GitHub Actions workflow runs the tests on every pull request.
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
