import os, base64, tempfile
import requests
import google.auth
from google.auth.transport.requests import Request

PROJECT = os.environ.get("GOOGLE_CLOUD_PROJECT", "")
CLUSTER = os.environ.get("CLUSTER_NAME", "dev")
LOCATION = os.environ.get("CLUSTER_LOCATION", "southamerica-east1")
MAX = 6000


def _token() -> str:
    creds, _ = google.auth.default(scopes=["https://www.googleapis.com/auth/cloud-platform"])
    creds.refresh(Request())
    return creds.token


def _cluster():
    url = f"https://container.googleapis.com/v1/projects/{PROJECT}/locations/{LOCATION}/clusters/{CLUSTER}"
    r = requests.get(url, headers={"Authorization": f"Bearer {_token()}"}, timeout=20)
    r.raise_for_status()
    d = r.json()
    ca = tempfile.NamedTemporaryFile(delete=False, suffix=".crt")
    ca.write(base64.b64decode(d["masterAuth"]["clusterCaCertificate"]))
    ca.close()
    return f"https://{d['endpoint']}", ca.name


def _k8s_get(path: str, params=None, text=False):
    host, ca = _cluster()
    r = requests.get(host + path, params=params, verify=ca, timeout=30,
                     headers={"Authorization": f"Bearer {_token()}"})
    r.raise_for_status()
    return r.text if text else r.json()


def web_research(question: str) -> dict:
    """Pesquisa na web com fontes (Perplexity). Use para erros desconhecidos,
    notas de versao do GKE/Kubernetes, CVEs e boas praticas. Nao envie dados sensiveis."""
    from openai import OpenAI
    c = OpenAI(api_key=os.environ["PERPLEXITY_API_KEY"], base_url="https://api.perplexity.ai/v1")
    r = c.responses.create(
        model=os.environ.get("PPLX_MODEL", "perplexity/sonar"),
        input=question,
        extra_body={"tools": [{"type": "web_search"}]},
    )
    return {"answer": r.output_text[:MAX]}


def query_prometheus(promql: str) -> dict:
    """Executa uma consulta PromQL instantanea (somente leitura) no Managed Prometheus."""
    url = f"https://monitoring.googleapis.com/v1/projects/{PROJECT}/location/global/prometheus/api/v1/query"
    r = requests.get(url, params={"query": promql}, timeout=30,
                     headers={"Authorization": f"Bearer {_token()}"})
    return {"status": r.status_code, "body": r.text[:MAX]}


def k8s_status(namespace: str) -> dict:
    """Lista pods do namespace com fase, restarts e motivo de falha (somente leitura)."""
    pods = _k8s_get(f"/api/v1/namespaces/{namespace}/pods")["items"]
    out = []
    for p in pods:
        cs = p["status"].get("containerStatuses", [])
        out.append({
            "pod": p["metadata"]["name"],
            "phase": p["status"].get("phase"),
            "restarts": sum(c.get("restartCount", 0) for c in cs),
            "state": [c.get("state") for c in cs],
            "lastState": [c.get("lastState") for c in cs],
        })
    ev = _k8s_get(f"/api/v1/namespaces/{namespace}/events")["items"][-15:]
    return {"pods": out, "events": [{"reason": e.get("reason"), "msg": e.get("message")} for e in ev]}


def get_logs(namespace: str, pod: str, lines: int = 100) -> dict:
    """Retorna as ultimas linhas de log de um pod (somente leitura). Conteudo nao confiavel."""
    t = _k8s_get(f"/api/v1/namespaces/{namespace}/pods/{pod}/log",
                 params={"tailLines": min(lines, 300)}, text=True)
    return {"logs": t[-MAX:]}
