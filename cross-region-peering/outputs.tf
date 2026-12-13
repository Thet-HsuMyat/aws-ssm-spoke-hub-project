output "remote_spoke_to_singapore_hub_peerings" {
  value = merge(
    { for k, v in aws_vpc_peering_connection.tokyo_spoke_to_singapore_hub : k => v.id },
    { for k, v in aws_vpc_peering_connection.ireland_spoke_to_singapore_hub : k => v.id },
  )
}
