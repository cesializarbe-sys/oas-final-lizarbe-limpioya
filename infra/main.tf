locals {
  services = toset(["catalogo", "clientes", "pedidos"])
  tags     = { Proyecto = "AP10", Alumno = var.alumno }
}

data "aws_caller_identity" "current" {}
