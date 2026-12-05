# Una credencial por microservicio, generada por Terraform y guardada en Secrets Manager
resource "random_password" "service" {
  for_each = local.services
  length   = 32
  special  = false
}

resource "aws_secretsmanager_secret" "service" {
  for_each = local.services

  name                    = "limpioya/${each.key}-db"
  recovery_window_in_days = 0 # permite recrear el ambiente de inmediato
}

resource "aws_secretsmanager_secret_version" "service" {
  for_each = local.services

  secret_id = aws_secretsmanager_secret.service[each.key].id
  secret_string = jsonencode({
    DB_USER     = "${each.key}_user"
    DB_PASSWORD = random_password.service[each.key].result
  })
}
