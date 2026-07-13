variable "app_name" {
  type        = string
  description = "Application name"
}

variable "debug" {
  type        = bool
  description = "Enable debug logging"
  default     = false
}

variable "api_key" {
  type        = string
  description = "Upstream API key"
  sensitive   = true
}

variable "allowed_cidrs" {
  type    = list(string)
  default = ["10.0.0.0/8"]
}

variable "service" {
  type = object({
    image    = string
    replicas = optional(number, 1)
  })
  description = "Service deployment settings"
}

variable "overrides" {
  type        = any
  description = "Free-form overrides, falls back to textarea"
  default     = {}
}
