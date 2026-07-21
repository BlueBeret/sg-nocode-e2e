terraform {
  required_version = ">= 1.4"
}

# provider-free resource so the module plans without cloud credentials
resource "terraform_data" "example" {
  input = var.app_name
}

output "echo" {
  value = terraform_data.example.output
}
