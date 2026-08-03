# every declaration below is valid Terraform and parses with python-hcl2 7.3.1
# each one makes the structured generator emit a uiSchema that rjsf cannot render
# or that silently drops the sensitive marking, see review.md for the finding

# --- Finding 1: sensitive on a container type -------------------------------

variable "cfg" {
  type = object({
    host = string
    port = number
  })
  description = "sensitive object, ui:widget password lands on an object, rjsf ObjectField ignores it and the value renders in clear text"
  sensitive   = true
  default = {
    host = "db.internal"
    port = 5432
  }
}

variable "tags" {
  type        = list(string)
  description = "sensitive array, rjsf ArrayField resolves ui:widget through getWidget where password is absent from the array widget map, so it throws"
  sensitive   = true
  default     = ["alpha", "beta"]
}

variable "labels" {
  type        = map(string)
  description = "sensitive map, object schema, same silent loss of masking as cfg"
  sensitive   = true
  default     = {}
}

variable "ports" {
  type        = set(number)
  description = "sensitive set, array schema, same throw as tags"
  sensitive   = true
  default     = [8080]
}

# --- Finding 2: sensitive on an unrenderable type ---------------------------

variable "blob" {
  type        = any
  description = "raw field textarea overwritten by password, ui:options rows 5 is left behind with no textarea to apply to"
  sensitive   = true
  default     = {}
}

# --- Finding 3: validation block the brace scanner would corrupt ------------

variable "prefix" {
  type        = string
  description = "error_message carries an unbalanced brace, the strip fallback counts braces without tracking strings"
  default     = "app"

  validation {
    condition     = length(var.prefix) > 0
    error_message = "prefix must start with a { character"
  }
}

# --- Control: sensitive on a scalar, the only correct password case ---------

variable "db_password" {
  type        = string
  description = "sensitive string, ui:widget password is valid here"
  sensitive   = true
  default     = "hunter2"
}

variable "app_name" {
  type        = string
  description = "Application name"
}
