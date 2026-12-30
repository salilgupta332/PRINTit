provider "aws" {
  region = "ap-south-1"
}

resource "aws_vpc" "printit_vpc" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "printit_vpc"
  }
}

resource "aws_internet_gateway" "printit_igw" {
  vpc_id = aws_vpc.printit_vpc.id

  tags = {
    Name = "printit_igw"
  }
}

# ── Public Subnets ────────────────────────────────────────────────────────
resource "aws_subnet" "public_subnets" {
  count = 2

  vpc_id                  = aws_vpc.printit_vpc.id
  cidr_block              = var.public_subnets_cidr[count.index]
  availability_zone       = var.azs[count.index]
  map_public_ip_on_launch = true

  tags = {
    Name                                        = "public-subnet-${count.index}"
    "kubernetes.io/role/elb"                    = "1"
    "kubernetes.io/cluster/printit-cluster"     = "shared"
  }
}

# ── Private Subnets ───────────────────────────────────────────────────────
resource "aws_subnet" "private_subnets" {
  count = 2

  vpc_id            = aws_vpc.printit_vpc.id
  cidr_block        = var.private_subnets_cidr[count.index]
  availability_zone = var.azs[count.index]

  tags = {
    Name                                        = "private-subnet-${count.index}"
    "kubernetes.io/role/internal-elb"           = "1"
    "kubernetes.io/cluster/printit-cluster"     = "shared"
  }
}

# ── Public Route Table ────────────────────────────────────────────────────
resource "aws_route_table" "public_rt" {
  vpc_id = aws_vpc.printit_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.printit_igw.id
  }

  tags = {
    Name = "printit-public-rt"
  }
}

resource "aws_route_table_association" "public_assoc" {
  count = 2

  subnet_id      = aws_subnet.public_subnets[count.index].id
  route_table_id = aws_route_table.public_rt.id
}

# ── NAT Gateway (for private subnet outbound access) ─────────────────────
resource "aws_eip" "nat" {
  domain = "vpc"

  tags = {
    Name = "printit-nat-eip"
  }
}

resource "aws_nat_gateway" "printit_nat" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public_subnets[0].id  # NAT must live in public subnet

  tags = {
    Name = "printit-nat"
  }

  depends_on = [aws_internet_gateway.printit_igw]
}

# ── Private Route Table ───────────────────────────────────────────────────
resource "aws_route_table" "private_rt" {
  vpc_id = aws_vpc.printit_vpc.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.printit_nat.id
  }

  tags = {
    Name = "printit-private-rt"
  }
}

resource "aws_route_table_association" "private_assoc" {
  count = 2

  subnet_id      = aws_subnet.private_subnets[count.index].id
  route_table_id = aws_route_table.private_rt.id
}