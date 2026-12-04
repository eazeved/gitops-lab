# Lab Platform GCP v2
GKE Autopilot + Terraform + Infracost + ArgoCD + Cloud Build + Cloud Run + Managed Prometheus + Kyverno + Agente IA (Gemini + Perplexity)

## Uso
```bash
cp scripts/env.sh.example scripts/env.sh   # edite BILLING_ACCOUNT, PERPLEXITY_API_KEY
source scripts/env.sh
bash scripts/run-all.sh                    # ou rode os scripts abaixo, um a um
```

## Ordem de execucao
| # | Script | O que faz |
|---|---|---|
| 00 | 00-bootstrap.sh | Projeto, billing, APIs, bucket de state |
| 01 | 01-preflight.sh | Valida ferramentas (gcloud, plugin GKE, terraform, helm, infracost...) |
| 02 | 02-terraform-plan.sh | init, fmt, validate, plan |
| 03 | 03-cost.sh | **Infracost**: estimativa mensal + gate de orcamento + relatorios |
| 04 | 04-terraform-apply.sh | apply + credenciais do cluster |
| 05 | 05-argocd.sh | Repo GitOps, ArgoCD, app-of-apps, ApplicationSet |
| 06 | 06-build-deploy.sh | Cloud Build -> Artifact Registry -> commit GitOps |
| 07 | 07-cloudrun.sh | Mesma imagem no Cloud Run |
| 08 | 08-observability.sh | PodMonitoring, carga, Grafana |
| 09 | 09-policies.sh | Kyverno (Audit -> Enforce) |
| 10 | 10-agent.sh | SRE Copilot (ADK + Gemini + Perplexity) |
| 11 | 11-backstage.md | Backstage (manual, opcional) |
| 99 | 99-destroy.sh | Destroi tudo |

Custos: `reports/cost.html` e `reports/cost.json` sao gerados no passo 03. Re-rode o 03 apos qualquer mudanca de Terraform.
