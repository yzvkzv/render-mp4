import os, time, json, base64
from pathlib import Path
import requests

class Client:
    def __init__(self, retries=4):
        key=os.getenv("OPENAI_API_KEY")
        if not key: raise RuntimeError("Missing OPENAI_API_KEY GitHub Actions secret")
        self.s=requests.Session(); self.s.headers["Authorization"]="Bearer "+key
        self.retries=retries
        self.root=os.getenv("OPENAI_BASE_URL","https://api.openai.com/v1").rstrip("/")
    def post(self,path,**kw):
        last=None
        for i in range(self.retries):
            try:
                r=self.s.post(self.root+path,timeout=300,**kw)
            except requests.RequestException as e:
                last=e
                if i+1<self.retries:
                    time.sleep(min(30,3*(2**i)))
                    continue
                raise RuntimeError(f"OpenAI API network error after {self.retries} attempts: {e}") from e
            if r.ok:
                return r
            try:
                payload=r.json()
                err=payload.get("error",{})
                code=err.get("code") or err.get("type") or "unknown_error"
                message=err.get("message") or r.text[:1200]
            except Exception:
                code="http_error"; message=r.text[:1200]
            # Insufficient quota and billing errors will not be fixed by retrying.
            if r.status_code==429 and code in ("insufficient_quota","billing_hard_limit_reached"):
                raise RuntimeError(f"OpenAI API quota/billing error (429, {code}): {message}. Check API billing, credits, and project limits at https://platform.openai.com/settings/organization/billing/overview")
            retryable=r.status_code in (429,500,502,503,504)
            if retryable and i+1<self.retries:
                retry_after=r.headers.get("Retry-After")
                try: delay=float(retry_after) if retry_after else min(45,5*(2**i))
                except ValueError: delay=min(45,5*(2**i))
                print(f"OpenAI API returned HTTP {r.status_code} ({code}); retry {i+1}/{self.retries-1} in {delay}s",flush=True)
                time.sleep(delay)
                continue
            raise RuntimeError(f"OpenAI API request failed: HTTP {r.status_code} ({code}): {message}")
        raise RuntimeError(f"OpenAI API request failed after retries: {last}")
    def json_story(self,model,system,user):
        d=self.post("/chat/completions",json={"model":model,"messages":[{"role":"system","content":system},{"role":"user","content":user}],"response_format":{"type":"json_object"},"temperature":0.8}).json()
        return json.loads(d["choices"][0]["message"]["content"])
    def image(self,model,prompt,size,quality,path):
        d=self.post("/images/generations",json={"model":model,"prompt":prompt,"size":size,"quality":quality,"n":1}).json()["data"][0]
        raw=base64.b64decode(d["b64_json"]) if d.get("b64_json") else self.s.get(d["url"],timeout=300).content
        path.parent.mkdir(parents=True,exist_ok=True); path.write_bytes(raw)
    def speech(self,model,voice,text,path):
        r=self.post("/audio/speech",json={"model":model,"voice":voice,"input":text,"response_format":"wav","instructions":"Speak naturally in Indonesian, warm cinematic storytelling voice, clear diction, moderate pace."})
        path.parent.mkdir(parents=True,exist_ok=True); path.write_bytes(r.content)
