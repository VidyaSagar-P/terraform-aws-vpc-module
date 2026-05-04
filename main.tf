# VPC
resource "aws_vpc" "main" {
  cidr_block       = var.cidr_block

  tags = merge(
    var.common_tags,
    {
    Name = local.project_name
    }
  )
}

# Creating IGT and associating with VPC
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = merge(
    var.common_tags,
    {
    Name = local.project_name
    }
  )
}

# Creating 6 subnets.. 
# Public subnets
resource "aws_subnet" "public" {
  count = length(var.public_subnet_cidrs)
  vpc_id     = aws_vpc.main.id
  cidr_block = var.public_subnet_cidrs[count.index]
  availability_zone = local.az_names[count.index]
  map_public_ip_on_launch = true

  tags = merge(
    var.common_tags,
    {
    Name = "${local.project_name}-public-${local.az_names[count.index]}"
    }
  )
}

# Private subnets
resource "aws_subnet" "private" {
  count = length(var.private_subnet_cidrs)
  vpc_id     = aws_vpc.main.id
  cidr_block = var.private_subnet_cidrs[count.index]
  availability_zone = local.az_names[count.index]
  map_public_ip_on_launch = true

  tags = merge(
    var.common_tags,
    {
    Name = "${local.project_name}-private-${local.az_names[count.index]}"
    }
  )
}

resource "aws_subnet" "database" {
  count = length(var.database_subnet_cidrs)
  vpc_id     = aws_vpc.main.id
  cidr_block = var.database_subnet_cidrs[count.index]
  availability_zone = local.az_names[count.index]
  map_public_ip_on_launch = true

  tags = merge(
    var.common_tags,
    {
    Name = "${local.project_name}-database-${local.az_names[count.index]}"
    }
  )
}

# Creating a subnet group and associate database subnets with the group
resource "aws_db_subnet_group" "default" {
  name       = local.project_name
  subnet_ids = aws_subnet.database[*].id

  tags = merge(
    var.common_tags,
    {
    Name = "${local.project_name}"
    }
  )
}

# creating EIP for static IPs
resource "aws_eip" "nat" {
  domain   = "vpc"
}

# Creating NAT gateway for private subnets to outgoing traffic
resource "aws_nat_gateway" "main" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public[0].id

  tags = merge(
    var.common_tags,
    {
    Name = "${local.project_name}"
    }
  )

  # To ensure proper ordering, it is recommended to add an explicit dependency
  # on the Internet Gateway for the VPC.
  depends_on = [aws_internet_gateway.main]
}


# route tables
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id
 
  tags = merge(
    var.common_tags,
    {
    Name = "${var.project_name}-public"
    }
  )  
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id
 
  tags = merge(
    var.common_tags,
    {
    Name = "${var.project_name}-private"
    }
  )  
}

resource "aws_route_table" "database" {
  vpc_id = aws_vpc.main.id
 
  tags = merge(
    var.common_tags,
    {
    Name = "${var.project_name}-database"
    }
  )  
}

# Creating and associating routes with route
resource "aws_route" "public" {
  route_table_id            = aws_route_table.public.id
  destination_cidr_block    = "0.0.0.0/0"
  gateway_id = aws_internet_gateway.main.id
}

resource "aws_route" "private" {
  route_table_id            = aws_route_table.private.id
  destination_cidr_block    = "0.0.0.0/0"
  nat_gateway_id = aws_nat_gateway.main.id
}

resource "aws_route" "database" {
  route_table_id            = aws_route_table.database.id
  destination_cidr_block    = "0.0.0.0/0"
  nat_gateway_id = aws_nat_gateway.main.id
}

# Associate route tables with subnets
resource "aws_route_table_association" "public" {
  count = length(var.public_subnet_cidrs)
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "private" {
  count = length(var.private_subnet_cidrs)
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private.id
}

resource "aws_route_table_association" "database" {
  count = length(var.database_subnet_cidrs)
  subnet_id      = aws_subnet.database[count.index].id
  route_table_id = aws_route_table.database.id
}