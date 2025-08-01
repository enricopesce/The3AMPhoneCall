terraform {
  required_providers {
    oci = {
      source = "oracle/oci"
    }
  }
}

provider "oci" {
  region = var.region
}

data "oci_identity_availability_domains" "ads" {
  compartment_id = var.compartment_ocid
}

data "oci_core_images" "oracle_linux" {
  compartment_id           = var.compartment_ocid
  operating_system         = "Oracle Linux"
  operating_system_version = "8"
  shape                    = var.instance_shape
  sort_by                  = "TIMECREATED"
  sort_order               = "DESC"
}

resource "oci_core_vcn" "healthcare_vcn" {
  compartment_id = var.compartment_ocid
  cidr_blocks    = ["10.0.0.0/16"]
  display_name   = "healthcare-demo-vcn"
  dns_label      = "healthcare"
}

resource "oci_core_internet_gateway" "healthcare_igw" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.healthcare_vcn.id
  display_name   = "healthcare-demo-igw"
  enabled        = true
}

resource "oci_core_route_table" "healthcare_rt" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.healthcare_vcn.id
  display_name   = "healthcare-demo-rt"

  route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_internet_gateway.healthcare_igw.id
  }
}

resource "oci_core_security_list" "healthcare_sl" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.healthcare_vcn.id
  display_name   = "healthcare-demo-sl"

  egress_security_rules {
    destination = "0.0.0.0/0"
    protocol    = "all"
    stateless   = false
  }

  ingress_security_rules {
    source   = "0.0.0.0/0"
    protocol = "6"
    stateless = false
    tcp_options {
      min = 22
      max = 22
    }
  }

  ingress_security_rules {
    source   = "0.0.0.0/0"
    protocol = "6"
    stateless = false
    tcp_options {
      min = 5000
      max = 5000
    }
  }

  ingress_security_rules {
    source   = "0.0.0.0/0"
    protocol = "1"
    stateless = false
    icmp_options {
      type = 3
      code = 4
    }
  }
}

resource "oci_core_subnet" "healthcare_subnet" {
  compartment_id             = var.compartment_ocid
  vcn_id                     = oci_core_vcn.healthcare_vcn.id
  cidr_block                 = "10.0.1.0/24"
  display_name               = "healthcare-demo-subnet"
  dns_label                  = "healthcare"
  route_table_id             = oci_core_route_table.healthcare_rt.id
  security_list_ids          = [oci_core_security_list.healthcare_sl.id]
  prohibit_public_ip_on_vnic = false
}

resource "oci_core_instance" "healthcare_vm" {
  compartment_id      = var.compartment_ocid
  availability_domain = data.oci_identity_availability_domains.ads.availability_domains[0].name
  display_name        = "healthcare-demo-vm"
  shape               = var.instance_shape

  dynamic "shape_config" {
    for_each = length(regexall("Flex", var.instance_shape)) > 0 ? [1] : []
    content {
      ocpus         = var.instance_ocpus
      memory_in_gbs = var.instance_memory_gb
    }
  }

  create_vnic_details {
    subnet_id        = oci_core_subnet.healthcare_subnet.id
    display_name     = "healthcare-demo-vnic"
    assign_public_ip = true
  }

  source_details {
    source_type = "image"
    source_id   = data.oci_core_images.oracle_linux.images[0].id
  }

  metadata = {
    ssh_authorized_keys = file(var.ssh_public_key_path)
    user_data           = base64encode(file("${path.module}/user_data.sh"))
  }
}