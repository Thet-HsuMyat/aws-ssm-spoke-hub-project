output "hub_peering_connections" {
  value = {
    singapore_tokyo   = aws_vpc_peering_connection.singapore_hub_to_tokyo_hub.id
    singapore_ireland = aws_vpc_peering_connection.singapore_hub_to_ireland_hub.id
  }
}

output "remote_spoke_to_singapore_hub_peerings" {
  value = merge(
    { for k, v in aws_vpc_peering_connection.tokyo_spoke_to_singapore_hub : k => v.id },
    { for k, v in aws_vpc_peering_connection.ireland_spoke_to_singapore_hub : k => v.id },
  )
}
