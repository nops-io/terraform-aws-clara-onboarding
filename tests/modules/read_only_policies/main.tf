# Test-only module: the Savings Analysis onboarding policies (Minimum and Full
# Platform, payer role and member-account child roles) are read-only.
#
# This mirrors Clara's rule (scripts/lib/aws-readonly-policies.mjs in nops-io/clara).
# An Allow may only grant:
#   - actions whose verb starts with Get, List, Describe, View, Search, Lookup or BatchGet
#   - apigateway:GET (API Gateway's read action)
#   - sts:AssumeRole, only on an nOps child role (every Resource must be one)
#   - the two Cost Explorer settings Clara keeps by product decision (read_only_exceptions)
# An Allow with NotAction is always a problem: it grants everything it doesn't list.
# Deny statements are not checked.
#
# To add a write, change Clara's rule first, then read_only_exceptions here.
# tests/read_only_policies.tftest.hcl runs this module.

terraform {
  required_version = ">= 1.6.0"
}

variable "extra_documents" {
  description = "More policy documents to check, as JSON strings keyed by label. Used to test the rule itself."
  type        = map(string)
  default     = {}
}

variable "include_module_policies" {
  description = "Check this repository's policies. False checks only extra_documents."
  type        = bool
  default     = true
}

locals {
  repo_root = "${path.module}/../../.."

  read_only_exceptions = [
    "ce:CreateAnomalyMonitor",
    "ce:StartSavingsPlansPurchaseRecommendationGeneration",
  ]

  nops_child_role_arns = [
    "arn:aws:iam::*:role/nops-sa-child-role",
    "arn:aws:iam::*:role/nops-sa-child-role-minimal",
  ]

  read_verb = "^(Get|List|Describe|View|Search|Lookup|BatchGet)"

  # Payer role policies, attached by modules/savings-analysis/iam.tf. The deny lists
  # hold only Deny statements; they are checked so a stray Allow there is caught too.
  payer_files = [
    "minimum-platform.json",
    "full-platform.json",
    "full-deny-1.json",
    "full-deny-2.json",
    "full-s3-data-deny.json",
  ]

  payer_documents = {
    for f in(var.include_module_policies ? local.payer_files : []) :
    "modules/savings-analysis/policies/${f}" => jsondecode(file("${local.repo_root}/modules/savings-analysis/policies/${f}"))
  }

  # Member-account child role templates (CloudFormation). yamldecode doesn't know the
  # CloudFormation short tags, so they are dropped first; the values stay. Only policy
  # documents are read from them, never the role's trust policy.
  child_templates = [
    "nops-sa-child-role.yaml",
    "nops-sa-child-role-minimal.yaml",
  ]

  cfn_tag = "/!(Ref|GetAtt|Sub|Join|If|Select|Split|ImportValue|FindInMap|Equals|Not|And|Or|Condition|Base64|GetAZs|Cidr) /"

  child_parsed = {
    for f in(var.include_module_policies ? local.child_templates : []) :
    f => yamldecode(replace(file("${local.repo_root}/modules/child-roles/templates/${f}"), local.cfn_tag, ""))
  }

  child_documents = merge([
    for f, t in local.child_parsed : merge(
      {
        for id, r in try(t.Resources, {}) :
        "modules/child-roles/templates/${f} ${id}" => r.Properties.PolicyDocument
        if can(r.Properties.PolicyDocument)
      },
      merge([
        for id, r in try(t.Resources, {}) : {
          for i, p in try(r.Properties.Policies, []) :
          "modules/child-roles/templates/${f} ${id} Policies[${i}]" => p.PolicyDocument
        }
      ]...)
    )
  ]...)

  extra = { for label, doc in var.extra_documents : label => jsondecode(doc) }

  documents = merge(local.payer_documents, local.child_documents, local.extra)

  # Every policy file must hold at least one policy document, so a renamed resource or
  # a template that fails to parse into the expected shape can't pass silently.
  files_without_policies = concat(
    [for f in keys(local.child_parsed) : "modules/child-roles/templates/${f}: no policy documents found"
    if length([for label in keys(local.child_documents) : label if startswith(label, "modules/child-roles/templates/${f} ")]) == 0],
    [for label, doc in local.documents : "${label}: no statements found" if length(try(tolist(doc.Statement), [doc.Statement])) == 0],
  )

  statements = flatten([
    for label, doc in local.documents : [
      for s in try(tolist(doc.Statement), [doc.Statement]) : {
        label      = label
        allow      = try(s.Effect, "") == "Allow"
        not_action = can(s.NotAction)
        actions    = try(tolist(s.Action), [s.Action], [])
        resources  = try(tolist(s.Resource), [s.Resource], [])
      }
    ]
  ])

  violations = concat(
    local.files_without_policies,
    [for s in local.statements : "${s.label}: an Allow with NotAction grants every action it doesn't list" if s.allow && s.not_action],
    flatten([
      for s in local.statements : [
        for a in s.actions : "${s.label}: allows ${a}"
        if s.allow && !s.not_action && !(
          a == "apigateway:GET" ||
          contains(local.read_only_exceptions, a) ||
          (
            a == "sts:AssumeRole"
            ? length(s.resources) > 0 && alltrue([for r in s.resources : try(contains(local.nops_child_role_arns, r), false)])
            : can(regex(local.read_verb, try(split(":", a)[1], "")))
          )
        )
      ]
    ]),
  )
}

output "documents_checked" {
  description = "Labels of every policy document checked."
  value       = sort(keys(local.documents))
}

output "violations" {
  description = "Allows that are not reads. Empty when every policy is read-only."
  value       = local.violations
}
