# Every declaration below is valid Terraform. Each one makes the structured
# schema generator emit a JSON Schema that rjsf cannot render or that
# contradicts itself. See review.md for the matching finding.

# --- Finding 1: "any" inside a container ------------------------------------

variable "block_public_access_exclusions" {
  type        = map(any)
  description = "map(any) becomes {\"type\":\"object\"} with no additionalProperties"
  default     = {}
}

variable "raw_list" {
  type        = list(any)
  description = "list(any) becomes {\"type\":\"array\"} with no items"
  default     = []
}

variable "passthrough" {
  type        = object({ extra = optional(any) })
  description = "object attribute typed any becomes a typeless {}"
  default     = {}
}

# --- Finding 2: default contradicts the derived type ------------------------

variable "encryption_config" {
  description = "no type attribute, object default, textarea widget gets a dict"
  default     = {}
}

variable "retention_days" {
  type        = number
  description = "Terraform converts the string, the generator does not"
  default     = "30"
}

variable "enable_logging" {
  type        = bool
  description = "boolean property carrying a string default"
  default     = "true"
}

# --- Finding 3: parse failures degrade with no log --------------------------

variable "greeting_config" {
  type        = object({ greeting = optional(string, "say \"hi\"") })
  description = "escaped quotes in an optional default"
  default     = {}
}

variable "scaling" {
  type        = object({ threshold = optional(number, 1e3) })
  description = "scientific notation in an optional default"
  default     = {}
}

variable "zone_config" {
  type        = object({ zones = optional(list(string), ["a", "b"]) })
  description = "list of strings as an optional default"
  default     = {}
}

# --- Findings 4 and 5: tuple keywords -------------------------------------

variable "coordinates" {
  type        = tuple([string, number])
  description = "draft-07 items array under an unversioned $schema"
  default     = ["origin", 0]
}

variable "empty_tuple" {
  type        = tuple([])
  description = "empty items array defeats the fixed array renderer"
  default     = []
}

# --- Control: this one is correct and must keep working ---------------------

variable "app_name" {
  type        = string
  description = "Application name"
}
