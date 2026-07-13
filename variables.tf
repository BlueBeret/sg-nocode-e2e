variable "endpoint" {
  type = object({
    address  = string
    protocol = optional(string, "STANDARD")
    port     = optional(number, 8080)
    secure   = optional(bool, false)
  })
  description = "Object with optional attributes and defaults"
}

variable "cpu_options" {
  type = object({
    core_count       = optional(number)
    threads_per_core = optional(number)
  })
  default = {}
}
