variable "external_id" {
  type        = string
  sensitive   = true
  description = "ExternalId for the central role trust (NopsCMCrossAccountAssume)."

  validation {
    condition     = length(var.external_id) >= 8
    error_message = "external_id must be at least 8 characters."
  }
}

variable "sharesave_external_id" {
  type        = string
  sensitive   = true
  description = "ExternalId for the ShareSave role trust. May differ from external_id."

  validation {
    condition     = length(var.sharesave_external_id) >= 8
    error_message = "sharesave_external_id must be at least 8 characters."
  }
}

variable "cm_bridge_principal_arn" {
  type        = string
  description = "Clara role that assumes the central role. Production default."
  default     = "arn:aws:iam::861341088565:role/NopsCMCentralClientAccountAssume"

  validation {
    condition     = can(regex("^arn:aws:iam::[0-9]{12}:role/.+$", var.cm_bridge_principal_arn))
    error_message = "cm_bridge_principal_arn must be an IAM role ARN."
  }
}

variable "sharesave_bridge_principal_arn" {
  type        = string
  description = "Clara role that assumes the ShareSave role. Production default."
  default     = "arn:aws:iam::861341088565:role/CrossAccountSharesaveMgt"

  validation {
    condition     = can(regex("^arn:aws:iam::[0-9]{12}:role/.+$", var.sharesave_bridge_principal_arn))
    error_message = "sharesave_bridge_principal_arn must be an IAM role ARN."
  }
}

variable "sharesave_template" {
  type        = string
  description = "dual (default): the API role nops-sharesave-mgt and the console role nops-sharesave-mgt-console, as Clara's Commitment Management wizard deploys them. single: the API role only."
  default     = "dual"

  validation {
    condition     = contains(["dual", "single"], var.sharesave_template)
    error_message = "sharesave_template must be \"dual\" or \"single\"."
  }
}

variable "console_access_account_id" {
  type        = string
  description = "Account whose root principal may use the ShareSave console role (Switch Role). Used with sharesave_template = dual."
  default     = "857624037201"

  validation {
    condition     = can(regex("^[0-9]{12}$", var.console_access_account_id))
    error_message = "console_access_account_id must be a 12-digit AWS account id."
  }
}

variable "organizational_unit_ids" {
  type        = list(string)
  description = "Organization root id or OU ids for the child read role StackSet. The payer account is never a target."

  validation {
    condition     = length(var.organizational_unit_ids) > 0
    error_message = "At least one organizational unit id or the root id is required."
  }
}

variable "stack_set_region" {
  type        = string
  description = "Region the stack instances deploy to. IAM is global, so one region is enough. The StackSet itself is always managed in the default provider's region, so point that provider at a region your organization allows. null deploys the instances to us-east-1."
  default     = null
}

variable "tags" {
  type        = map(string)
  description = "Tags for the stacks and the StackSet."
  default     = {}
}
