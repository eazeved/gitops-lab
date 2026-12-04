import subprocess, sys, yaml, requests, os

url = sys.argv[1]
tok = subprocess.check_output(["gcloud", "auth", "print-identity-token"], text=True).strip()
sc = yaml.safe_load(open(os.path.join(os.path.dirname(__file__), "scenarios.yaml")))
ok = 0
for s in sc:
    print(f"\n== {s['name']} ==\nExecute: {s['setup']}")
    input("ENTER quando o cenario estiver ativo... ")
    r = requests.post(f"{url}/investigate", headers={"Authorization": f"Bearer {tok}"},
                      json={"text": f"Pods do namespace dev com problema ({s['name']}). Investigue."}, timeout=300)
    rep = r.json().get("report", "")
    hit = all(k.lower() in rep.lower() for k in s["expect"])
    ok += hit
    print("OK" if hit else "FALHOU", "\n", rep[:600])
print(f"\nAcertos: {ok}/{len(sc)}")
