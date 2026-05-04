output "vpc_id" {
  value = aws_vpc.main.id
}


output "default_vpc" {
  value = data.aws_vpc.default
}

output "default_subnet" {
  value = data.aws_route_table.main
}