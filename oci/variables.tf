variable "oci_availability_domain" {
  description = "Tenancy-prefixed availability domain name for the OCI compute instance, for example tjxx:eu-amsterdam-1-AD-1."
  type        = string
  sensitive   = true

  validation {
    condition     = length(regexall("^[^:]+:.+-AD-[0-9]+$", var.oci_availability_domain)) > 0
    error_message = "Availability domain must be the exact tenancy-prefixed OCI name, for example tjxx:eu-amsterdam-1-AD-1."
  }
}

variable "oci_compartment_ocid" {
  description = "OCI compartment OCID that owns the network and compute resources."
  type        = string
  sensitive   = true
}

variable "image_id" {
  description = "Optional custom OCI image OCID. When null, the latest Ubuntu 24.04 image for the selected shape is used."
  type        = string
  default     = null
  nullable    = true
}

variable "oci_ssh_authorized_keys" {
  description = "SSH authorized keys content injected into the OCI instance metadata."
  type        = string
  sensitive   = true

  validation {
    condition     = length(trimspace(var.oci_ssh_authorized_keys)) > 0
    error_message = "SSH authorized keys must not be empty."
  }
}

variable "ssh_ingress_cidr" {
  description = "CIDR block allowed to reach the instance over SSH."
  type        = string
  sensitive   = true

  validation {
    condition     = can(cidrhost(var.ssh_ingress_cidr, 0))
    error_message = "SSH ingress CIDR must be a valid IPv4 CIDR block."
  }
}

variable "tailscale_auth_key" {
  description = "Tailscale auth key used by cloud-init to enroll the OCI instance."
  type        = string
  sensitive   = true

  validation {
    condition     = length(trimspace(var.tailscale_auth_key)) > 0
    error_message = "Tailscale auth key must not be empty."
  }
}
