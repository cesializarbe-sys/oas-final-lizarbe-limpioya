# Solo los nodos del cluster pueden llegar a la base de datos
resource "aws_security_group" "rds" {
  name_prefix = "limpioya-rds-"
  description = "PostgreSQL solo desde los nodos EKS"
  vpc_id      = module.vpc.vpc_id
}

resource "aws_vpc_security_group_ingress_rule" "rds_from_nodes" {
  security_group_id            = aws_security_group.rds.id
  referenced_security_group_id = module.eks.node_security_group_id
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
}

resource "aws_db_instance" "main" {
  identifier     = "limpioya-db"
  engine         = "postgres"
  engine_version = "17"
  instance_class = "db.t4g.micro"

  allocated_storage = 20
  storage_type      = "gp3"
  storage_encrypted = true

  db_name  = "limpioya"
  username = "admin_limpioya"
  # RDS genera la clave y la guarda en Secrets Manager
  manage_master_user_password = true

  db_subnet_group_name   = module.vpc.database_subnet_group_name
  vpc_security_group_ids = [aws_security_group.rds.id]
  publicly_accessible    = false
  multi_az               = false

  backup_retention_period  = 0
  skip_final_snapshot      = true
  delete_automated_backups = true
}
