import os, time, json, base64
from pathlib import Path
import requests

class Client:
    def __init__(self, retries=3):
        key=os.getenv("OPENAI_API_KEY")
        if not key: raise RuntimeError("Missing OPENAI_API_KEY GitHub Actions secret")
        self.s=requests.Session(); self.s.headers["Authorization"]="Bearer "+key; self.retries=retries
        self.root=os.getenv("OPENAI_BASE_URL","https://api.openai.com/v1").rstrip("/")
    def post(self,path,**kw):
        for i in range(self.retries):
            r=self.s.post(self.root+path,timeout=300,**kw)
            if r.status_code in (429,500,502,503,504): time.sleep(3*(2**i)); continue
            r.raise_for_status(); return r
        r.raise_for_status()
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
