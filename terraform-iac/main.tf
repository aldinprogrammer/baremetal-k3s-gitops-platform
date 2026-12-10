# 1. Buat DNS CNAME iac.treo.my.id di Cloudflare
resource "cloudflare_record" "iac_dns" {
  zone_id = var.cloudflare_zone_id
  name    = "iac"
  content = "${var.tunnel_id}.cfargotunnel.com"
  type    = "CNAME"
  ttl     = 1
  proxied = true
}

# 2. Buat Namespace baru di K3s
resource "kubernetes_namespace" "iac_ns" {
  metadata {
    name = "iac-demo"
  }
}

# 3. Deploy aplikasi ringan (traefik/whoami) dengan 2 replika
resource "kubernetes_deployment" "iac_app" {
  metadata {
    name      = "whoami-deploy"
    namespace = kubernetes_namespace.iac_ns.metadata[0].name
    labels = {
      app = "iac-whoami"
    }
  }

  spec {
    replicas = 2
    selector {
      match_labels = {
        app = "iac-whoami"
      }
    }
    template {
      metadata {
        labels = {
          app = "iac-whoami"
        }
      }
      spec {
        container {
          image = "traefik/whoami"
          name  = "whoami"
          port {
            container_port = 80
          }
        }
      }
    }
  }
}

# 4. Buat Service untuk Load Balancing 2 replika
resource "kubernetes_service" "iac_svc" {
  metadata {
    name      = "whoami-svc"
    namespace = kubernetes_namespace.iac_ns.metadata[0].name
  }
  spec {
    selector = {
      app = "iac-whoami"
    }
    port {
      port        = 80
      target_port = 80
    }
  }
}

# 5. Buat Ingress agar bisa diakses via iac.treo.my.id
resource "kubernetes_ingress_v1" "iac_ingress" {
  metadata {
    name      = "whoami-ingress"
    namespace = kubernetes_namespace.iac_ns.metadata[0].name
  }
  spec {
    ingress_class_name = "traefik"
    rule {
      host = "iac.treo.my.id"
      http {
        path {
          path      = "/"
          path_type = "Prefix"
          backend {
            service {
              name = kubernetes_service.iac_svc.metadata[0].name
              port {
                number = 80
              }
            }
          }
        }
      }
    }
  }
}
