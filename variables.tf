variable "name" {
  type        = string
  description = "Resource name"
}

variable "enabled" {
  type        = bool
  description = "Toggle the resource on or off"
  default     = true
}

variable "replicas" {
  type    = number
  default = 2
}

variable "ratio" {
  type    = number
  default = 0.5
}

variable "untyped" {
  description = "No type declared, should fall back to textarea"
  default     = "free-form"
}
