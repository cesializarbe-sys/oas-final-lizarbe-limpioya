resource "aws_ecr_repository" "service" {
  for_each = local.services

  name         = "limpioya/${each.key}"
  force_delete = true

  image_scanning_configuration { scan_on_push = true }
}
