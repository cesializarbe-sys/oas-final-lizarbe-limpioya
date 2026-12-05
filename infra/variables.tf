variable "region" {
  type    = string
  default = "us-east-1"
}

variable "alumno" {
  type    = string
  default = "lizarbe-cesia"
}

variable "cluster_name" {
  type    = string
  default = "limpioya-eks"
}

variable "kubernetes_version" {
  type    = string
  default = "1.36"
}

variable "instance_type" {
  type    = string
  default = "t3.small"
  validation {
    condition     = contains(["t3.small", "c7i-flex.large"], var.instance_type)
    error_message = "Solo t3.small o c7i-flex.large."
  }
}

variable "alert_email" {
  description = "Correo que recibe las alarmas por SNS"
  type        = string
}

variable "github_subjects" {
  description = "Claims sub permitidos, p. ej. repo:owner@ID/repo@ID:ref:refs/heads/main"
  type        = list(string)
}

variable "alb_ready" {
  description = "true en la segunda aplicacion, cuando el Ingress ya creo el ALB"
  type        = bool
  default     = false
}
