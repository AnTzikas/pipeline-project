.PHONY: up down tunnel nodes

export KUBECONFIG := kubeconfig/cloud-platform.yaml

up:  ## Provision infra, wait for SSM, configure the cluster
	cd terraform && terraform apply -auto-approve
	@echo ">> Waiting for 3 nodes to register with SSM..."
	@until [ "$$(aws ssm describe-instance-information --output text \
		--query 'InstanceInformationList[*].PingStatus' | grep -o Online | wc -l)" -ge 3 ]; do \
		echo "   ...waiting"; sleep 5; \
	done
	cd ansible && ansible-playbook site.yml
	@echo ">> Cluster up. Run 'make tunnel' (separate terminal), then 'make nodes'."

down:  ## Destroy everything
	cd terraform && terraform destroy -auto-approve

tunnel:  ## SSM port-forward localhost:6443 -> server:6443 (keep running)
	@SERVER_ID=$$(cd terraform && terraform output -json node_instance_ids \
		| python3 -c "import sys,json;print(json.load(sys.stdin)['server'])"); \
	echo ">> Forwarding localhost:6443 -> $$SERVER_ID (Ctrl-C to stop)"; \
	aws ssm start-session --target $$SERVER_ID \
		--document-name AWS-StartPortForwardingSession \
		--parameters '{"portNumber":["6443"],"localPortNumber":["6443"]}'

nodes:  ## Show cluster nodes (needs 'make tunnel' running)
	@KUBECONFIG=kubeconfig/cloud-platform.yaml kubectl get nodes -o wide

argocd:  ## Bootstrap ArgoCD: install + repo credential + root app-of-apps
	kubectl get namespace argocd >/dev/null 2>&1 || kubectl create namespace argocd
	helm repo add argo https://argoproj.github.io/argo-helm
	helm upgrade --install argocd argo/argo-cd -n argocd -f gitops/platform/argocd/values.yaml
	kubectl create secret generic repo-pipeline-project -n argocd \
		--from-literal=type=git \
		--from-literal=url=git@github.com:AnTzikas/pipeline-project.git \
		--from-file=sshPrivateKey=$(HOME)/.ssh/argocd-deploy \
		--dry-run=client -o yaml | kubectl apply -f -
	kubectl label secret repo-pipeline-project -n argocd \
		argocd.argoproj.io/secret-type=repository --overwrite
	kubectl apply -f gitops/bootstrap/root.yaml
	@echo ">> ArgoCD bootstrapped. Root app-of-apps applied; children will sync from Git."