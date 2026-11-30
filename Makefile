SHELL   := /bin/bash
CILIUM_VERSION := 1.20.5
ARGOCD_CHART_VERSION := 10.20.0
TF      := terraform -chdir=terraform/talos
PVE_ENV := source $(HOME)/.config/homelab/proxmox.env

.PHONY: help plan apply kubeconfig cilium argocd bootstrap rebuild status vault-init vault-unseal vault-status backup backup-timer

help:            ## Show targets
	@grep -E '^[a-z-]+:.*##' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  %-12s %s\n", $$1, $$2}'

plan:            ## Terraform plan for the Talos cluster (saved to tfplan)
	$(PVE_ENV) && $(TF) init -input=false >/dev/null && $(TF) plan -out=tfplan

apply:           ## Apply the saved plan
	$(PVE_ENV) && $(TF) apply tfplan && rm -f terraform/talos/tfplan

kubeconfig:      ## Write kubeconfig + talosconfig from Terraform outputs
	mkdir -p $(HOME)/.kube $(HOME)/.talos
	$(TF) output -raw kubeconfig  > $(HOME)/.kube/config  && chmod 600 $(HOME)/.kube/config
	$(TF) output -raw talosconfig > $(HOME)/.talos/config && chmod 600 $(HOME)/.talos/config

cilium:          ## Install/upgrade Cilium (CNI) from gitops/bootstrap
	helm repo add cilium https://helm.cilium.io >/dev/null 2>&1; helm repo update cilium >/dev/null
	helm upgrade --install cilium cilium/cilium --version $(CILIUM_VERSION) -n kube-system -f gitops/bootstrap/cilium-values.yaml --wait --timeout 10m

argocd:          ## Install Argo CD and hand over to GitOps (root app)
	helm repo add argo https://argoproj.github.io/argo-helm >/dev/null 2>&1; helm repo update argo >/dev/null
	helm upgrade --install argocd argo/argo-cd --version $(ARGOCD_CHART_VERSION) -n argocd --create-namespace -f gitops/bootstrap/argocd-values.yaml --wait --timeout 10m
	kubectl apply -f gitops/bootstrap/root-app.yaml

bootstrap: cilium argocd   ## Cilium + Argo CD

rebuild: plan apply kubeconfig bootstrap   ## Whole cluster from zero

status:          ## Quick health overview
	kubectl get nodes -o wide; kubectl get applications -n argocd; kubectl get svc -A | grep LoadBalancer

vault-init:      ## OpenBao first-time init + unseal + configure (keys -> ~/.config/homelab, 600)
	scripts/openbao.sh init

vault-unseal:    ## Unseal OpenBao after a reboot
	scripts/openbao.sh unseal

vault-status:    ## OpenBao seal status
	scripts/openbao.sh status

backup:          ## Take an etcd snapshot now (~/backups/etcd)
	scripts/etcd-backup.sh

backup-timer:    ## Install the daily etcd snapshot timer on the devbox (sudo)
	sudo install -m 644 ops/systemd/etcd-backup.service ops/systemd/etcd-backup.timer /etc/systemd/system/
	sudo systemctl daemon-reload && sudo systemctl enable --now etcd-backup.timer
	systemctl list-timers etcd-backup.timer --no-pager
