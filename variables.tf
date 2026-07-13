variable "extra" {
  type        = any
  description = "Type any, must fall back to textarea"
  default     = {}
}

variable "legacy_list" {
  type    = "list"
  default = []
}

variable "bare_map" {
  type    = map
  default = {}
}

variable "escaped_default" {
  type = object({
    pattern = optional(string, "say \"hi\"")
  })
  default = {}
}

variable "string_list_default" {
  type = object({
    names = optional(list(string), ["a", "b"])
  })
  default = {}
}

variable "sci_default" {
  type    = number
  default = 1e3
}
