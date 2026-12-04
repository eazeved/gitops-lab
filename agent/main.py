import base64, json, os, time, uuid
from fastapi import FastAPI, Request
from google.adk.runners import Runner
from google.adk.sessions import InMemorySessionService
from google.genai import types
from sre_agent.agent import root_agent

app = FastAPI()
svc = InMemorySessionService()
runner = Runner(agent=root_agent, app_name="sre_copilot", session_service=svc)


async def investigate(text: str) -> str:
    sid = str(uuid.uuid4())
    await svc.create_session(app_name="sre_copilot", user_id="alert", session_id=sid)
    msg = types.Content(role="user", parts=[types.Part(text=text)])
    final = ""
    async for ev in runner.run_async(user_id="alert", session_id=sid, new_message=msg):
        if ev.is_final_response() and ev.content and ev.content.parts:
            final = "".join(p.text or "" for p in ev.content.parts)
    return final


def save(report: str):
    b = os.environ.get("REPORT_BUCKET")
    if not b:
        return None
    from google.cloud import storage
    name = f"reports/{int(time.time())}.md"
    storage.Client().bucket(b).blob(name).upload_from_string(report, content_type="text/markdown")
    return f"gs://{b}/{name}"


@app.get("/healthz")
def health():
    return {"ok": True}


@app.post("/investigate")
async def inv(req: Request):
    body = await req.json()
    rep = await investigate(body.get("text", "Investigue o namespace dev."))
    return {"report": rep, "saved": save(rep)}


@app.post("/alert")
async def alert(req: Request):
    env = await req.json()
    data = base64.b64decode(env["message"]["data"]).decode()
    try:
        inc = json.loads(data).get("incident", {})
        text = f"Alerta: {inc.get('policy_name')} | {inc.get('summary')} | recurso: {inc.get('resource_name')}. Investigue namespace dev."
    except Exception:
        text = f"Alerta bruto: {data[:1500]}"
    rep = await investigate(text)
    return {"saved": save(rep)}
