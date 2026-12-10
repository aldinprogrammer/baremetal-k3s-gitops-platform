output "live_url" {
  value = "https://iac.treo.my.id"
}

output "cloudflare_dns_id" {
  value = cloudflare_record.iac_dns.id
}

output "kubernetes_namespace" {
  value = kubernetes_namespace.iac_ns.metadata[0].name
}
