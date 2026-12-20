resource "aws_security_group" "frontend" {
  name        = "${var.name}-frontend-sg"
  description = "Frontend: HTTP/HTTPS from internet"
  vpc_id      = var.vpc_id
  tags        = { Name = "${var.name}-frontend-sg" }
}

resource "aws_security_group" "backend" {
  name        = "${var.name}-backend-sg"
  description = "Backend: API port only"
  vpc_id      = var.vpc_id
  tags        = { Name = "${var.name}-backend-sg" }
}

resource "aws_security_group" "rds" {
  name        = "${var.name}-rds-sg"
  description = "RDS: DB port from backend SG only"
  vpc_id      = var.vpc_id
  tags        = { Name = "${var.name}-rds-sg" }
}

# ---- frontend ----
resource "aws_vpc_security_group_ingress_rule" "fe_http" {
  security_group_id = aws_security_group.frontend.id
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_ingress_rule" "fe_https" {
  security_group_id = aws_security_group.frontend.id
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_ingress_rule" "fe_ssh" {
  security_group_id = aws_security_group.frontend.id
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = var.devops_cidr
}

resource "aws_vpc_security_group_ingress_rule" "fe_node" {
  security_group_id = aws_security_group.frontend.id
  ip_protocol       = "tcp"
  from_port         = 9100
  to_port           = 9100
  cidr_ipv4         = var.devops_cidr
}

resource "aws_vpc_security_group_egress_rule" "fe_all" {
  security_group_id = aws_security_group.frontend.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

# ---- backend ----
resource "aws_vpc_security_group_ingress_rule" "be_api" {
  security_group_id = aws_security_group.backend.id
  ip_protocol       = "tcp"
  from_port         = var.backend_port
  to_port           = var.backend_port
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_ingress_rule" "be_ssh" {
  security_group_id = aws_security_group.backend.id
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = var.devops_cidr
}

resource "aws_vpc_security_group_ingress_rule" "be_node" {
  security_group_id = aws_security_group.backend.id
  ip_protocol       = "tcp"
  from_port         = 9100
  to_port           = 9100
  cidr_ipv4         = var.devops_cidr
}

resource "aws_vpc_security_group_egress_rule" "be_all" {
  security_group_id = aws_security_group.backend.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

# ---- rds ----
resource "aws_vpc_security_group_ingress_rule" "rds_from_backend" {
  security_group_id            = aws_security_group.rds.id
  ip_protocol                  = "tcp"
  from_port                    = var.db_port
  to_port                      = var.db_port
  referenced_security_group_id = aws_security_group.backend.id
}
