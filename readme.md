# 🚀 Production-Grade Bare-Metal Kubernetes & GitOps Platform

![Kubernetes](https://img.shields.io/badge/Kubernetes-K3s-326CE5?style=for-the-badge&logo=kubernetes&logoColor=white)
![ArgoCD](https://img.shields.io/badge/GitOps-ArgoCD-EF7B4D?style=for-the-badge&logo=argo&logoColor=white)
![Terraform](https://img.shields.io/badge/IaC-Terraform-7B42BC?style=for-the-badge&logo=terraform&logoColor=white)
![Cloudflare](https://img.shields.io/badge/Zero--Trust-Cloudflare_Tunnel-F38020?style=for-the-badge&logo=cloudflare&logoColor=white)
![GitHub Actions](https://img.shields.io/badge/CI%2FCD-GitHub_Actions-2088FF?style=for-the-badge&logo=github-actions&logoColor=white)
![Grafana](https://img.shields.io/badge/Observability-Prometheus_%26_Grafana-F46800?style=for-the-badge&logo=grafana&logoColor=white)

An end-to-end, production-style **Cloud-Native DevOps Platform** built from scratch on **bare-metal Ubuntu Server**. This project demonstrates enterprise DevOps practices including Zero-Trust networking without public port forwarding, automated GitOps CI/CD, progressive Canary delivery, multi-provider Infrastructure as Code (IaC), encrypted secrets in Git, stateful persistence, and full-stack observability.

---

## 🏗️ System Architecture

```mermaid
flowchart TB
    User(["🌐 End Users / Browser"]) -->|HTTPS / TLS| CF["☁️ Cloudflare Edge & DNS"]
    CF <-->|"Encrypted Tunnel (HTTP/2 IPv4)"| CFD["🛡️ cloudflared Daemon (Ubuntu Host)"]
    CFD -->|"localhost:80"| Traefik["🔀 Traefik Ingress Controller (K3s)"]

    subgraph K3s ["🧠 Bare-Metal K3s Kubernetes Cluster"]
        direction TB
        Traefik -->|"app.treo.my.id"| WebApp["📦 Web App (Deployment)"]
        Traefik -->|"canary.treo.my.id"| Canary["🐤 Canary App (Argo Rollouts 25% -> 100%)"]
        Traefik -->|"iac.treo.my.id"| IaCApp["🏗️ Terraform-Managed App (whoami)"]
        Traefik -->|"argocd.treo.my.id"| ArgoCD["🐙 ArgoCD Server"]
        Traefik -->|"grafana.treo.my.id"| Grafana["📊 Grafana Dashboard"]

        WebApp --- DB[("🐘 PostgreSQL + PVC Storage")]
        SealedCtrl["🔐 Sealed Secrets Controller"] -.->|Decrypts| DB
        Promtail["🪵 Promtail Agents"] -->|Ships Logs| Loki["🗄️ Loki"]
        Prom["📈 Prometheus"] -->|Scrapes Metrics| K3s
        Grafana -->|Queries| Prom
        Grafana -->|Queries| Loki
    end

    Dev(["👨‍💻 Developer"]) -->|git push| AppRepo["📁 GitHub: app-src"]
    AppRepo -->|Triggers| GHA["🤖 GitHub Actions CI"]
    GHA -->|Pushes Image| DockerHub["🐳 Docker Hub"]
    GHA -->|Updates SHA Tag| GitOpsRepo["📁 GitHub: k8s-manifests"]
    ArgoCD <-->|"Auto-Sync & Self-Heal"| GitOpsRepo

    TF["⚡ Terraform IaC"] -->|Provisions DNS| CF
    TF -->|Provisions Namespaces & Apps| K3s
```

---

## ✨ Key Capabilities & Implementation Phases

### 1. Bare-Metal Kubernetes & Zero-Trust Networking
* **K3s Cluster:** Lightweight production-ready Kubernetes (`v1.28.4+k3s2`) running on Ubuntu Server with built-in **Traefik Ingress Controller** and `local-path` storage provisioner.
* **Cloudflare Zero-Trust Tunnel:** Configured `cloudflared` via CLI and managed as a `systemd` service routing wildcard traffic (`*.treo.my.id`) directly to Traefik. Eliminates router port forwarding, hides the origin IP, and provides automatic edge TLS termination.

### 2. Decoupled GitOps CI/CD Pipeline
* **CI (GitHub Actions):** Automatically builds Docker images on push to `main`, pushes immutable commit-SHA tagged images to Docker Hub, and commits the updated tag to a separate manifests repository.
* **CD (ArgoCD):** Continuously monitors the `k8s-manifests` repository with **Auto-Sync** and **Self-Heal** enabled, preventing configuration drift and authenticating securely to private repositories via scoped Personal Access Tokens.

### 3. Progressive Delivery (Canary Deployment)
* **Argo Rollouts:** Replaced standard Kubernetes `Deployment` objects with `Rollout` resources (`canary-demo` namespace).
* **Traffic Shifting & Rollback:** Configured staged canary rollouts (`25% traffic -> manual pause gate -> 50% -> 15s stabilization -> 100%`) with instant `abort` rollback capabilities.

### 4. Multi-Provider Infrastructure as Code (IaC)
* **Terraform:** Simultaneously manages **Cloudflare DNS (`cloudflare/cloudflare`)** and **Kubernetes resources (`hashicorp/kubernetes`)** in a single declarative state.
* **Security Hygiene:** Sensitive tokens and IDs are isolated in `terraform.tfvars` (excluded from Git via `.gitignore`).

### 5. Stateful Workloads & Git-Safe Secret Management
* **Persistent PostgreSQL:** Deployed stateful database workloads backed by `PersistentVolumeClaims` (`local-path` StorageClass), verified via **Chaos Engineering** (pod deletion recovery without data loss).
* **Bitnami Sealed Secrets (`kubeseal`):** Encrypted all database credentials asymmetrically before committing to Git (`SealedSecret` CRD), ensuring zero plain-text secrets ever touch version control.

### 6. Full-Stack Observability (Metrics & Centralized Logging)
* **Metrics & Dashboards:** Deployed `kube-prometheus-stack` via **Helm** for real-time node CPU/memory/network and Kubernetes pod telemetry in Grafana.
* **Centralized Log Aggregation:** Deployed `loki-stack` (**Loki + Promtail**) to stream and query container logs across all namespaces (`default`, `argocd`, `monitoring`) in real-time via Grafana Explore.

---

## 📂 Repository Structure

```text
.
├── .github/workflows/       # GitHub Actions CI pipeline definitions
├── k8s-manifests/           # GitOps Kubernetes manifests (Web App & Stateful DB)
│   ├── database/            # PostgreSQL Deployment, PVC, Service, and SealedSecret
│   └── ...                  # Application Deployment, Service, and Ingress
├── canary-demo/             # Argo Rollouts Canary strategy manifests
├── terraform-iac/           # Multi-provider Terraform IaC (Cloudflare + K8s)
│   ├── providers.tf
│   ├── variables.tf
│   ├── main.tf
│   └── terraform.tfvars.example
├── docs/screenshots/        # Live cluster & dashboard verification proofs
├── .gitignore
└── README.md
```

---

## 🛠️ Real-World Troubleshooting & Engineering Decisions

Building and operating this stack on bare-metal surfaced several real-world production issues that were diagnosed and resolved:

1. **Cloudflare Tunnel QUIC/UDP Instability on Local ISP:**
   * *Symptom:* Frequent `failed to accept QUIC stream: timeout` and IPv6 dial drops causing intermittent downtime.
   * *Fix:* Modified the `cloudflared` systemd unit flags to enforce TCP-based HTTP/2 and IPv4 (`--protocol http2 --edge-ip-version 4`), resulting in 100% tunnel stability.
2. **Kubernetes CRD Annotation Size Limit (`262144 bytes`):**
   * *Symptom:* Large CRDs (`applicationsets.argoproj.io`, `rollouts.argoproj.io`) failed during standard client-side `kubectl apply`.
   * *Fix:* Adopted **Server-Side Apply** (`kubectl apply --server-side --force-conflicts`) to bypass client-side last-applied-configuration annotation limits.
3. **Grafana `CrashLoopBackOff` from Datasource Provisioning Conflict:**
   * *Symptom:* After installing `loki-stack`, Grafana failed startup with `Only one datasource per organization can be marked as default` because both Prometheus and Loki ConfigMaps set `isDefault: true`.
   * *Fix:* Inspected pod logs and datasource ConfigMaps (`grafana_datasource=1`), then resolved cleanly via Helm upgrade (`--set loki.isDefault=false`) followed by a zero-downtime rolling restart.
4. **SealedSecret Ownership Conflict with ArgoCD Self-Heal:**
   * *Symptom:* Transitioning from plain-text `Secret` to `SealedSecret` triggered `Resource already exists and is not managed by SealedSecret`, while ArgoCD's fast reconciliation loop recreated the legacy secret upon deletion.
   * *Fix:* Temporarily paused ArgoCD Auto-Sync, purged the unmanaged `Secret`, re-encrypted with `--scope cluster-wide`, synced the `SealedSecret`, and re-enabled Auto-Sync.

---

## 📸 Visual Proof & Verification

### ArgoCD GitOps & SealedSecrets Sync
![ArgoCD Healthy](docs/screenshots/argocd-healthy.png)
![SealedSecrets Sync](docs/screenshots/argocd-sealed-secrets-healthy.png)

### Grafana Metrics & Loki Centralized Logs
![Grafana Metrics](docs/screenshots/grafana-monitoring.png)
![Grafana Loki Logs](docs/screenshots/grafana-loki-logs.png)

### Terraform IaC Apply & Live Output
![Terraform Apply Output](docs/screenshots/terraform-iac-apply-outputs.png)
![Terraform Live Output](docs/screenshots/terraform-iac-status.png)


### Argo Rollouts Canary Deployment
![Canary Rollout Healty](docs/screenshots/cannary-rollout-status-healthy.png)
![Canary Rollout Paused](docs/screenshots/cannary-rollout-status-paused.png)

---

## 👤 Author

**Aldin** — Aspiring DevOps / Site Reliability Engineer
*   GitHub: [@aldinprogrammer](https://github.com/aldinprogrammer)
