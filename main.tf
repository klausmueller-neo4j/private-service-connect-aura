resource "google_project_service" "compute_api" {
  project            = var.project_id
  service            = "compute.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "dns_api" {
  project            = var.project_id
  service            = "dns.googleapis.com"
  disable_on_destroy = false
}

resource "google_compute_network" "vpc" {
  name                            = var.network_name
  auto_create_subnetworks         = false
  delete_default_routes_on_create = false

  depends_on = [google_project_service.compute_api]
}

resource "google_compute_subnetwork" "subnets" {
  for_each                 = var.subnets
  name                     = each.key
  ip_cidr_range            = each.value.ip_cidr_range
  region                   = coalesce(try(each.value.region, null), var.region)
  network                  = google_compute_network.vpc.id
  private_ip_google_access = try(each.value.private_ip_google_access, true)

  depends_on = [google_compute_network.vpc]
}

resource "google_compute_address" "psc_ip" {
  name         = "psc-endpoint-ip"
  region       = var.region
  address_type = "INTERNAL"
  purpose      = "GCE_ENDPOINT"
  subnetwork   = google_compute_subnetwork.subnets[var.psc_subnet_name].id
  depends_on   = [google_compute_subnetwork.subnets]
}

resource "google_compute_forwarding_rule" "psc_endpoint" {
  name                  = "psc-endpoint-aura"
  region                = var.region
  network               = google_compute_network.vpc.id
  subnetwork            = google_compute_subnetwork.subnets[var.psc_subnet_name].id
  ip_address            = google_compute_address.psc_ip.self_link
  load_balancing_scheme = ""
  target                = var.aura_service_attachment
  depends_on            = [google_compute_address.psc_ip]
}

resource "google_compute_firewall" "allow_ssh" {
  name    = "allow-ssh-to-test-vm"
  network = google_compute_network.vpc.name

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  source_ranges = var.ssh_source_ranges
}

data "google_compute_image" "debian" {
  family  = "debian-12"
  project = "debian-cloud"
}

resource "google_compute_instance" "test_vm" {
  count        = var.create_test_vm ? 1 : 0
  name         = var.test_vm_name
  machine_type = var.test_vm_machine_type
  zone         = var.test_vm_zone

  boot_disk {
    initialize_params {
      image = data.google_compute_image.debian.self_link
      size  = 10
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.subnets[var.test_vm_subnet_name].self_link

    # assign ephemeral external IP for easy SSH; set to null to remove
    access_config {}
  }

  metadata = {
    enable-oslogin = "TRUE"
  }

  metadata_startup_script = <<-EOT
    #!/bin/bash
    set -eu
    apt-get update -y
    apt-get install -y curl dnsutils netcat-openbsd jq
  EOT

  tags = ["ssh"]

  depends_on = [google_compute_firewall.allow_ssh]
}

# Response policy to override Aura FQDN to PSC IP inside this VPC
resource "google_dns_response_policy" "neo4j_policy" {
  response_policy_name = "neo4j-aura-policy"

  networks {
    network_url = google_compute_network.vpc.id
  }

  depends_on = [google_project_service.dns_api]
}

resource "google_dns_response_policy_rule" "neo4j_rule" {
  response_policy = google_dns_response_policy.neo4j_policy.response_policy_name
  rule_name       = "neo4j-aura-localdata"
  dns_name        = var.aura_fqdn

  local_data {
    local_datas {
      name    = var.aura_fqdn
      type    = "A"
      ttl     = 300
      rrdatas = [google_compute_address.psc_ip.address]
    }
  }
}