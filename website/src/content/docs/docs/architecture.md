---
title: Architecture
description: Understand Pyahu K8s ownership and installation layers.
---

Pyahu K8s separates cloud resources, shared cluster services and application resources. Each layer has a different owner and change cycle.

<div class="ocf-layers">
  <div class="ocf-layer"><strong>Applications</strong><p>Your manifests, namespaces, databases, topics, queues and routes.</p></div>
  <div class="ocf-layer"><strong>Kubernetes foundation</strong><p>Helmfile profiles for edge, TLS, GitOps, observability and optional service operators.</p></div>
  <div class="ocf-layer"><strong>Cloud foundation</strong><p>Terraform for the VCN, subnets, security rules, OKE, Bastion and node pools.</p></div>
  <div class="ocf-layer"><strong>Provider</strong><p>OCI today. Additional clouds must implement the same provider contract.</p></div>
</div>

## Cluster service ownership

Helmfile selects releases by profile. The installer applies custom resource definitions (CRDs) and controllers before the resources that depend on them and limits installation concurrency. It writes an operation checkpoint before installing and, after a successful apply, records the installation state and removes the checkpoint.

### Traffic and TLS

Start with the [Gateway manifest](https://github.com/pyahu/open-cluster-foundation/blob/main/kubernetes/production-base/manifests/gateway.yaml). Check the listener names, route attachment policy and certificate references before attaching an application route. A certificate issuer needs credentials for your domain. If traffic stops, [follow the request from the listener to the backend](https://guides.pyahu.io/guides/gateway-api/#edge-status).

### Delivery

Helmfile installs Argo CD. Choose which repositories and namespaces each Argo CD project can manage. Before enabling automatic sync, [decide which changes Argo CD should undo](https://guides.pyahu.io/guides/gitops-argocd/#sync-drift).

### Observability

Prometheus stores metrics. Grafana Alloy ships logs to Loki. Tempo accepts traces over OTLP. Grafana queries the three backends. Check [the values for each component](https://github.com/pyahu/open-cluster-foundation/tree/main/kubernetes/production-base/values) before choosing retention and storage. The starter profile is for evaluation. Review [durable storage and high availability](https://github.com/pyahu/open-cluster-foundation/blob/main/docs/production-ha.md) before relying on telemetry during a failure. To investigate a request, [match its trace to the application logs](https://guides.pyahu.io/guides/cluster-observability/#sig-join).

## Application ownership

Pyahu K8s supplies examples for PostgreSQL, Kafka, RabbitMQ, probes and network access. Teams copy and adapt those resources. Pyahu K8s does not choose application capacity, retention or recovery objectives.

## Cloud ownership

Terraform owns the resources declared by the OCI foundation. A small number of security list fields are intentionally shared with the OCI cloud controller because Kubernetes Services need to manage NodePort paths. These lifecycle boundaries are documented and tested.

## Why the split matters

- A Kubernetes profile can evolve without rebuilding the cloud network.
- A new provider can implement the cloud contract without copying the service layer.
- Operators can review Terraform plans separately from rendered Kubernetes changes.
- Existing clusters keep a compatibility path instead of silently receiving fresh defaults.

Read the [implementation decisions](https://github.com/pyahu/open-cluster-foundation/blob/main/docs/implementation-decisions.md) for the rationale behind safety sensitive defaults and ownership boundaries.
