variable "rules" {
  type = map(object({
    action   = string
    priority = optional(number, 100)
  }))
  description = "Map of rule objects"
  default     = {}
}

variable "listeners" {
  type = list(object({
    port     = number
    protocol = optional(string, "HTTP")
  }))
  default = []
}

variable "pair" {
  type    = tuple([string, number])
  default = ["a", 1]
}

variable "matrix" {
  type = set(object({
    row = number
    col = number
  }))
  default = []
}
