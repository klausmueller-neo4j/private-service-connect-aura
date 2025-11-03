variable "project_id" {
  description = "GCP project ID"
  type        = string
}

variable "region" {
  description = "GCP region for subnets"
  type        = string
  default     = "us-central1"
}

variable "network_name" {
  description = "Name of the VPC network"
  type        = string
  default     = "example-vpc"
}

variable "subnets" {
  description = "Map of subnet configurations keyed by name"
  type = map(object({
    ip_cidr_range            = string
    region                   = optional(string)
    private_ip_google_access = optional(bool, true)
  }))

  default = {
    subnet-a = {
      ip_cidr_range = "10.10.0.0/24"
      region        = "us-central1"
    }
    subnet-b = {
      ip_cidr_range = "10.10.1.0/24"
      region        = "us-central1"
    }
  }
}

variable "psc_subnet_name" {
  type        = string
  description = "Subnet key from var.subnets used for the PSC endpoint"
  default     = "subnet-a"
}

variable "aura_service_attachment" {
  type        = string
  description = "Aura service attachment URL"
}

variable "aura_fqdn" {
  description = "Aura instance FQDN (with trailing dot)"
  type        = string
}

variable "create_test_vm" {
  description = "Whether to create the test VM"
  type        = bool
  default     = true
}

variable "test_vm_name" {
  description = "Name of the test VM instance"
  type        = string
  default     = "psc-test"
}

variable "test_vm_zone" {
  description = "Zone for the test VM (must be in var.region)"
  type        = string
  default     = "europe-west1-b"
}

variable "test_vm_machine_type" {
  description = "Machine type for the test VM"
  type        = string
  default     = "e2-micro"
}

variable "test_vm_subnet_name" {
  description = "Subnet key from var.subnets for the test VM"
  type        = string
  default     = "subnet-a"
}

variable "ssh_source_ranges" {
  description = "CIDR ranges allowed to SSH to the test VM (use IAP or your IP)"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}