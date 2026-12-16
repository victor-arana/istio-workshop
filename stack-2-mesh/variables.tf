variable "istio_version" {
  description = "Must match istioctl, the docs and the sample manifests (exported as TF_VAR_istio_version on the VM)"
  type        = string
  default     = "1.32.0"
}

variable "istio_profile" {
  description = "Helm chart profile for istiod and the gateways (the docs' getting-started install uses demo)"
  type        = string
  default     = "demo"
}

variable "install_egress_gateway" {
  description = "Install an egress gateway (istio-egress, ClusterIP), as the demo profile does"
  type        = bool
  default     = true
}
