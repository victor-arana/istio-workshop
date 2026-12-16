data "kubernetes_service_v1" "ingress" {
  metadata {
    name      = "istio-ingress"
    namespace = "istio-system"
  }
  depends_on = [helm_release.ingress_gateway]
}

locals {
  gateway_ip = try(data.kubernetes_service_v1.ingress.status[0].load_balancer[0].ingress[0].ip, "")
}

output "gateway_ip" {
  value = local.gateway_ip
}

output "gateway_ip_hint" {
  value = "kubectl -n istio-system get svc istio-ingress -o jsonpath='{.status.loadBalancer.ingress[0].ip}'"
}

output "bookinfo_url" {
  value = "http://${local.gateway_ip}/productpage"
}

output "dashboards" {
  description = "Run on the VM, then tunnel the port from your computer: ssh -L <port>:localhost:<port> workshop@<vm-ip>"
  value = {
    kiali      = "istioctl dashboard kiali --browser=false       # http://localhost:20001"
    grafana    = "istioctl dashboard grafana --browser=false     # http://localhost:3000"
    prometheus = "istioctl dashboard prometheus --browser=false  # http://localhost:9090"
    jaeger     = "istioctl dashboard jaeger --browser=false      # http://localhost:16686"
  }
}
