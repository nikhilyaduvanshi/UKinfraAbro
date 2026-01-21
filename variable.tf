# -----------------------------
# VARIABLES
# -----------------------------
variable "location" {
  default = "UK South"
}

variable "resource_group_name" {
  default = "rg-prod-uksouth"
}

variable "admin_username" {
  default = "azureadmin"
}

variable "admin_password" {
  description = "VM admin password"
  sensitive   = true
}