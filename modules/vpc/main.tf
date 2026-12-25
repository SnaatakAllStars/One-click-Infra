resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.name_prefix}-vpc"
  }
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = {
    Name = "${var.name_prefix}-igw"
  }
}

# Public Subnets (ap-south-1a, ap-south-1b)
resource "aws_subnet" "public_a" {
  vpc_id                  = aws_vpc.this.id
  cidr_block              = var.public_subnet_cidrs[0]
  availability_zone       = var.azs[0]
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.name_prefix}-public-a"
  }
}

resource "aws_subnet" "public_b" {
  vpc_id                  = aws_vpc.this.id
  cidr_block              = var.public_subnet_cidrs[1]
  availability_zone       = var.azs[1]
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.name_prefix}-public-b"
  }
}

# Private Subnets (ap-south-1a)
resource "aws_subnet" "frontend" {
  vpc_id            = aws_vpc.this.id
  cidr_block        = var.frontend_subnet_cidr
  availability_zone = var.azs[0]

  tags = {
    Name = "${var.name_prefix}-frontend"
  }
}

resource "aws_subnet" "backend" {
  vpc_id            = aws_vpc.this.id
  cidr_block        = var.backend_subnet_cidr
  availability_zone = var.azs[0]

  tags = {
    Name = "${var.name_prefix}-backend"
  }
}

resource "aws_subnet" "database" {
  vpc_id            = aws_vpc.this.id
  cidr_block        = var.database_subnet_cidr
  availability_zone = var.azs[0]

  tags = {
    Name = "${var.name_prefix}-database"
  }
}

# Private Subnets (ap-south-1b)
resource "aws_subnet" "frontend_b" {
  vpc_id            = aws_vpc.this.id
  cidr_block        = "10.0.2.32/27"
  availability_zone = var.azs[1]

  tags = {
    Name = "${var.name_prefix}-frontend-b"
  }
}

resource "aws_subnet" "backend_b" {
  vpc_id            = aws_vpc.this.id
  cidr_block        = "10.0.1.128/25"
  availability_zone = var.azs[1]

  tags = {
    Name = "${var.name_prefix}-backend-b"
  }
}

resource "aws_subnet" "database_b" {
  vpc_id            = aws_vpc.this.id
  cidr_block        = "10.0.2.64/27"
  availability_zone = var.azs[1]

  tags = {
    Name = "${var.name_prefix}-database-b"
  }
}

# NAT Gateway in public-a
resource "aws_eip" "nat" {
  domain = "vpc"

  tags = {
    Name = "${var.name_prefix}-nat-eip"
  }
}

resource "aws_nat_gateway" "this" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public_a.id

  tags = {
    Name = "${var.name_prefix}-nat"
  }

  depends_on = [aws_internet_gateway.this]
}

# Public Route Table
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  }

  tags = {
    Name = "${var.name_prefix}-public-rt"
  }
}

resource "aws_route_table_association" "public_a" {
  subnet_id      = aws_subnet.public_a.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "public_b" {
  subnet_id      = aws_subnet.public_b.id
  route_table_id = aws_route_table.public.id
}

# Private Route Table
resource "aws_route_table" "private" {
  vpc_id = aws_vpc.this.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.this.id
  }

  tags = {
    Name = "${var.name_prefix}-private-rt"
  }
}

resource "aws_route_table_association" "frontend" {
  subnet_id      = aws_subnet.frontend.id
  route_table_id = aws_route_table.private.id
}

resource "aws_route_table_association" "backend" {
  subnet_id      = aws_subnet.backend.id
  route_table_id = aws_route_table.private.id
}

resource "aws_route_table_association" "database" {
  subnet_id      = aws_subnet.database.id
  route_table_id = aws_route_table.private.id
}

resource "aws_route_table_association" "frontend_b" {
  subnet_id      = aws_subnet.frontend_b.id
  route_table_id = aws_route_table.private.id
}

resource "aws_route_table_association" "backend_b" {
  subnet_id      = aws_subnet.backend_b.id
  route_table_id = aws_route_table.private.id
}

resource "aws_route_table_association" "database_b" {
  subnet_id      = aws_subnet.database_b.id
  route_table_id = aws_route_table.private.id
}

# Specific NACLs for Private Subnets (Frontend, Backend, Database)
resource "aws_network_acl" "frontend" {
  vpc_id     = aws_vpc.this.id
  subnet_ids = [aws_subnet.frontend.id, aws_subnet.frontend_b.id]

  # ALB -> Frontend (3000)
  ingress {
    protocol   = "tcp"
    rule_no    = 100
    action     = "allow"
    cidr_block = var.public_subnet_cidrs[0]
    from_port  = 3000
    to_port    = 3000
  }

  ingress {
    protocol   = "tcp"
    rule_no    = 110
    action     = "allow"
    cidr_block = var.public_subnet_cidrs[1]
    from_port  = 3000
    to_port    = 3000
  }

  # Bastion -> Frontend (SSH)
  ingress {
    protocol   = "tcp"
    rule_no    = 120
    action     = "allow"
    cidr_block = var.public_subnet_cidrs[0]
    from_port  = 22
    to_port    = 22
  }

  # Ephemeral return traffic
  ingress {
    protocol   = "tcp"
    rule_no    = 200
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 1024
    to_port    = 65535
  }

  # Outbound to Backend, Redis, HTTP/HTTPS, and ephemeral return
  egress {
    protocol   = "tcp"
    rule_no    = 100
    action     = "allow"
    cidr_block = var.backend_subnet_cidr
    from_port  = 8080
    to_port    = 8085
  }

  egress {
    protocol   = "tcp"
    rule_no    = 110
    action     = "allow"
    cidr_block = var.database_subnet_cidr
    from_port  = 6379
    to_port    = 6379
  }

  egress {
    protocol   = "tcp"
    rule_no    = 120
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 80
    to_port    = 80
  }

  egress {
    protocol   = "tcp"
    rule_no    = 130
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 443
    to_port    = 443
  }

  egress {
    protocol   = "tcp"
    rule_no    = 200
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 1024
    to_port    = 65535
  }

  tags = {
    Name = "${var.name_prefix}-frontend-nacl"
  }
}

resource "aws_network_acl" "backend" {
  vpc_id     = aws_vpc.this.id
  subnet_ids = [aws_subnet.backend.id, aws_subnet.backend_b.id]

  # ALB -> Backend (8080-8085)
  ingress {
    protocol   = "tcp"
    rule_no    = 100
    action     = "allow"
    cidr_block = var.public_subnet_cidrs[0]
    from_port  = 8080
    to_port    = 8085
  }

  ingress {
    protocol   = "tcp"
    rule_no    = 110
    action     = "allow"
    cidr_block = var.public_subnet_cidrs[1]
    from_port  = 8080
    to_port    = 8085
  }

  # Frontend -> Backend (8080-8085)
  ingress {
    protocol   = "tcp"
    rule_no    = 120
    action     = "allow"
    cidr_block = var.frontend_subnet_cidr
    from_port  = 8080
    to_port    = 8085
  }

  # Bastion -> Backend (SSH)
  ingress {
    protocol   = "tcp"
    rule_no    = 130
    action     = "allow"
    cidr_block = var.public_subnet_cidrs[0]
    from_port  = 22
    to_port    = 22
  }

  # Ephemeral return traffic
  ingress {
    protocol   = "tcp"
    rule_no    = 200
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 1024
    to_port    = 65535
  }

  # Outbound to Databases (Redis, ScyllaDB, PostgreSQL), HTTP/HTTPS, and ephemeral return
  egress {
    protocol   = "tcp"
    rule_no    = 100
    action     = "allow"
    cidr_block = var.database_subnet_cidr
    from_port  = 6379
    to_port    = 6379
  }

  egress {
    protocol   = "tcp"
    rule_no    = 110
    action     = "allow"
    cidr_block = var.database_subnet_cidr
    from_port  = 9042
    to_port    = 9042
  }

  egress {
    protocol   = "tcp"
    rule_no    = 120
    action     = "allow"
    cidr_block = var.database_subnet_cidr
    from_port  = 5432
    to_port    = 5432
  }

  egress {
    protocol   = "tcp"
    rule_no    = 130
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 80
    to_port    = 80
  }

  egress {
    protocol   = "tcp"
    rule_no    = 140
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 443
    to_port    = 443
  }

  egress {
    protocol   = "tcp"
    rule_no    = 200
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 1024
    to_port    = 65535
  }

  tags = {
    Name = "${var.name_prefix}-backend-nacl"
  }
}

resource "aws_network_acl" "database" {
  vpc_id     = aws_vpc.this.id
  subnet_ids = [aws_subnet.database.id, aws_subnet.database_b.id]

  # Frontend -> Redis (6379)
  ingress {
    protocol   = "tcp"
    rule_no    = 100
    action     = "allow"
    cidr_block = var.frontend_subnet_cidr
    from_port  = 6379
    to_port    = 6379
  }

  # Backend -> Redis (6379), ScyllaDB (9042), PostgreSQL (5432)
  ingress {
    protocol   = "tcp"
    rule_no    = 110
    action     = "allow"
    cidr_block = var.backend_subnet_cidr
    from_port  = 6379
    to_port    = 6379
  }

  ingress {
    protocol   = "tcp"
    rule_no    = 120
    action     = "allow"
    cidr_block = var.backend_subnet_cidr
    from_port  = 9042
    to_port    = 9042
  }

  ingress {
    protocol   = "tcp"
    rule_no    = 130
    action     = "allow"
    cidr_block = var.backend_subnet_cidr
    from_port  = 5432
    to_port    = 5432
  }

  # Bastion -> Database (SSH)
  ingress {
    protocol   = "tcp"
    rule_no    = 140
    action     = "allow"
    cidr_block = var.public_subnet_cidrs[0]
    from_port  = 22
    to_port    = 22
  }

  # Ephemeral return traffic
  ingress {
    protocol   = "tcp"
    rule_no    = 200
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 1024
    to_port    = 65535
  }

  # Outbound HTTP/HTTPS (package installs via NAT) and ephemeral return
  egress {
    protocol   = "tcp"
    rule_no    = 100
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 80
    to_port    = 80
  }

  egress {
    protocol   = "tcp"
    rule_no    = 110
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 443
    to_port    = 443
  }

  egress {
    protocol   = "tcp"
    rule_no    = 200
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 1024
    to_port    = 65535
  }

  tags = {
    Name = "${var.name_prefix}-database-nacl"
  }
}
