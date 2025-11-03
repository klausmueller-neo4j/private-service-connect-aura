output "vpc_name" {
  description = "VPC network name"
  value       = google_compute_network.vpc.name
}

output "vpc_self_link" {
  description = "VPC network self link"
  value       = google_compute_network.vpc.self_link
}

output "subnet_names" {
  description = "Names of created subnets"
  value       = [for s in google_compute_subnetwork.subnets : s.name]
}

output "subnet_self_links" {
  description = "Self links of created subnets"
  value       = [for s in google_compute_subnetwork.subnets : s.self_link]
}

output "test_vm_internal_ip" {
  description = "Internal IP of the test VM"
  value       = length(google_compute_instance.test_vm) > 0 ? google_compute_instance.test_vm[0].network_interface[0].network_ip : null
}

output "test_vm_external_ip" {
  description = "External IP of the test VM (if any)"
  value       = length(google_compute_instance.test_vm) > 0 ? try(google_compute_instance.test_vm[0].network_interface[0].access_config[0].nat_ip, null) : null
}