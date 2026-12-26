output "vpc_id" {
  description = "ID of the RetailTrack VPC"
  value       = aws_vpc.main.id
}