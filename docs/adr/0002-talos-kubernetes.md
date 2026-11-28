# ADR-0002: Kubernetes on Talos Linux, 3 control-plane nodes, Cilium

- **Status:** Accepted
- **Date:** 2026-11-28

## Context
We need a Kubernetes cluster that behaves like production on one Proxmox host with ~14 GB RAM.

## Decision
- **Talos Linux** as the node OS: immutable, API-driven, no SSH or shell, minimal attack surface.
- **3 control-plane nodes** (2 vCPU / 3.5 GB each), with workloads also scheduled on them.
  Three etcd members give quorum: the cluster survives the loss of one node.
  Four would still tolerate only one failure, so three is the efficient choice.
- **Kubernetes API behind a floating VIP** (`192.168.1.200`) managed by Talos, so clients do not depend on one node.
- **Cilium** as CNI with kube-proxy replacement (eBPF). The default CNI and kube-proxy are disabled.
- Talos image built by the **Image Factory** with the `qemu-guest-agent` extension, identified by a schematic hash.
- Separate Terraform root module (`terraform/talos`) with its own state, to limit the blast radius.

## Consequences
- Cluster secrets live in Terraform state, so **state is now a secret**. It is gitignored. Follow-up:
  encrypted remote backend.
- No SSH to nodes: all debugging goes through `talosctl` and the Kubernetes API.
- All three nodes share one physical host. This tolerates VM failures, not hardware failure. Accepted for a lab.

## Update (2026-11-28)
- Talos 1.14 moved to multi-document config. Configs are generated with the v1.13 contract for now (`config_contract`); hostname uses the `HostnameConfig` document.
- Follow-up: migrate patches to v1.14 documents (UnattendedInstallConfig, KubeNetworkConfig, KubeProxyConfig).
