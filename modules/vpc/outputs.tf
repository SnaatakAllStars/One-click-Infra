output "vpc_id" {
  value = aws_vpc.this.id
}

output "public_subnet_ids" {
  value = [aws_subnet.public_a.id, aws_subnet.public_b.id]
}

output "public_a_subnet_id" {
  value = aws_subnet.public_a.id
}

output "frontend_subnet_ids" {
  value = [aws_subnet.frontend.id, aws_subnet.frontend_b.id]
}

output "backend_subnet_ids" {
  value = [aws_subnet.backend.id, aws_subnet.backend_b.id]
}

output "database_subnet_id" {
  value = aws_subnet.database.id
}
