variable "subnet_ids" {
  type        = list(string)
  description = "Subnets to deploy into"
}

variable "ports" {
  type        = set(number)
  description = "Unique ports to expose"
  default     = [80, 443]
}

variable "tags" {
  type    = map(string)
  default = {}
}

variable "counts" {
  type    = list(number)
  default = [1, 2, 3]
}
