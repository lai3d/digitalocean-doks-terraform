variable "region" {
  description = "Spaces region for the state bucket."
  type        = string
  default     = "sgp1"
}

variable "name_prefix" {
  description = "State bucket name prefix; a random suffix is appended."
  type        = string
  default     = "tfstate"
}
