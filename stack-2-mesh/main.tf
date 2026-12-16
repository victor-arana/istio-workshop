locals {
  istio_repo = "https://istio-release.storage.googleapis.com/charts"
  # Sample manifests (addons, Bookinfo) are versioned by Istio's minor release branch.
  istio_minor = join(".", slice(split(".", var.istio_version), 0, 2))
  samples_url = "https://raw.githubusercontent.com/istio/istio/release-${local.istio_minor}/samples"

  # Istio's sample observability addons, as in the Istio docs (samples/addons).
  addon_urls = [for a in ["prometheus", "grafana", "kiali", "jaeger"] : "${local.samples_url}/addons/${a}.yaml"]
}

# The kubectl steps below use the kubeconfig that `az aks get-credentials` wrote (lab 0).

# ---- Bookinfo namespace (sidecar injection on)
resource "kubernetes_namespace" "bookinfo" {
  metadata {
    name   = "bookinfo"
    labels = { "istio-injection" = "enabled" }
  }
  depends_on = [helm_release.istiod]
}

# ---- Istio (upstream, via Helm), demo profile
# The equivalent of `istioctl install --set profile=demo`, through the Helm charts so that
# lab 7 (`helm upgrade istiod --reuse-values`) and scripts/restore-egress.sh keep working.
resource "helm_release" "istio_base" {
  name             = "istio-base"
  repository       = local.istio_repo
  chart            = "base"
  namespace        = "istio-system"
  create_namespace = true
  version          = var.istio_version
}

resource "helm_release" "istiod" {
  name       = "istiod"
  repository = local.istio_repo
  chart      = "istiod"
  namespace  = "istio-system"
  version    = var.istio_version
  wait       = true
  depends_on = [helm_release.istio_base]

  values = [yamlencode({
    profile = var.istio_profile # demo: access logs, 100% trace sampling, small requests, no HPA
    meshConfig = {
      accessLogFile = "/dev/stdout" # as the demo profile: every proxy logs every request
      # Where proxies send traces: the Jaeger addon's OTLP collector.
      extensionProviders = [{
        name = "jaeger"
        opentelemetry = {
          service = "jaeger-collector.istio-system.svc.cluster.local"
          port    = 4317
        }
      }]
    }
  })]
}

resource "helm_release" "ingress_gateway" {
  name       = "istio-ingress"
  repository = local.istio_repo
  chart      = "gateway"
  namespace  = "istio-system"
  version    = var.istio_version
  depends_on = [helm_release.istiod]

  set {
    name  = "profile"
    value = var.istio_profile
  }

  # Keep the client source IP so the IP-range lab works.
  set {
    name  = "service.externalTrafficPolicy"
    value = "Local"
  }
}

# The demo profile also ships an egress gateway (internal only).
resource "helm_release" "egress_gateway" {
  count      = var.install_egress_gateway ? 1 : 0
  name       = "istio-egress"
  repository = local.istio_repo
  chart      = "gateway"
  namespace  = "istio-system"
  version    = var.istio_version
  depends_on = [helm_release.istiod]

  set {
    name  = "profile"
    value = var.istio_profile
  }
  set {
    name  = "service.type"
    value = "ClusterIP"
  }
}

# ---- Observability addons: Prometheus, Grafana, Kiali, Jaeger (demo-grade samples)
resource "terraform_data" "addons" {
  depends_on = [helm_release.istiod]
  input      = { files = join(" ", [for u in local.addon_urls : "-f ${u}"]) }

  provisioner "local-exec" {
    command = <<-EOT
      kubectl apply ${self.input.files}
      kubectl -n istio-system wait --for=condition=Available --timeout=300s \
        deploy/prometheus deploy/grafana deploy/kiali deploy/jaeger
    EOT
  }

  provisioner "local-exec" {
    when       = destroy
    on_failure = continue
    command    = "kubectl delete --ignore-not-found ${self.input.files}"
  }
}

# Send 100% of the mesh's traces to Jaeger (Telemetry API).
resource "terraform_data" "tracing" {
  depends_on = [terraform_data.addons]
  input      = { file = "${abspath(path.module)}/manifests/tracing.yaml" }

  provisioner "local-exec" {
    command = "kubectl apply -f '${self.input.file}'"
  }

  provisioner "local-exec" {
    when       = destroy
    on_failure = continue
    command    = "kubectl delete --ignore-not-found -f '${self.input.file}'"
  }
}

# ---- Bookinfo, the sample application from the Istio docs
resource "terraform_data" "bookinfo" {
  depends_on = [kubernetes_namespace.bookinfo, helm_release.ingress_gateway]
  input = {
    app     = "${local.samples_url}/bookinfo/platform/kube/bookinfo.yaml"
    gateway = "${abspath(path.module)}/manifests/bookinfo-gateway.yaml"
  }

  # The namespace is deleted on destroy, which removes all of this with it.
  provisioner "local-exec" {
    command = <<-EOT
      kubectl apply -n bookinfo -f ${self.input.app}
      kubectl apply -n bookinfo -f '${self.input.gateway}'
      kubectl -n bookinfo wait --for=condition=Available --timeout=300s deploy --all
    EOT
  }
}
