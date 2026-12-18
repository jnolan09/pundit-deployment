variable "region" {
  description = "AWS Academy Learner Lab region"
  type        = string
  default     = "us-east-1"
}

variable "instance_type" {
  type    = string
  default = "t2.micro"
}

variable "instance_name" {
  type    = string
  default = "pundit"
}

variable "app_port" {
  type    = number
  default = 8000
}

variable "backend_repo_url" {
  description = "Public URL of the backend repo that the server clones"
  type        = string
  default     = "https://github.com/jnolan09/pundit-backend.git"
}

variable "db_identifier" {
  description = "RDS database identifier, as created in the console"
  type        = string
  default     = "database-1"
}

variable "db_name" {
  description = "Database inside RDS; postgres always exists"
  type        = string
  default     = "postgres"
}

variable "eip_name" {
  description = "Value of the lowercase name tag on the elastic IP"
  type        = string
  default     = "my_eip"
}

# Secrets: no real values here, because this repo is public.
# deploy.yml fills them from the GitHub secrets DB_PWD and ADMIN_KEY (TF_VAR_db_pwd, TF_VAR_admin_key).
# The empty defaults let destroy.yml run without them.
variable "db_pwd" {
  description = "RDS master password"
  type        = string
  default     = ""
  sensitive   = true
}

variable "admin_key" {
  description = "Key for the API's admin routes (X-Admin-Key header)"
  type        = string
  default     = ""
  sensitive   = true
}