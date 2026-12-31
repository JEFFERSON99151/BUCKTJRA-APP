import os
import subprocess
import platform
from datetime import datetime
from fastapi import FastAPI, WebSocket, WebSocketDisconnect
from fastapi.middleware.cors import CORSMiddleware
import uvicorn

app = FastAPI(title="BUCKTJRA Termux Neural Bridge")
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

ALLOWED_TASKS = {
    "status": "uname -a && uptime",
    "git_sync": "git pull origin main",
    "arch_map": "python3 media_pipeline/update_arch_map.py",
    "self_heal": "python3 media_pipeline/self_healing_audit.py",
    "disk_info": "df -h ~ | tail -n 1"
}

@app.get("/health")
def health():
    return {
        "status": "ONLINE",
        "node": "Termux-Android-Linux",
        "arch": platform.machine(),
        "time": datetime.utcnow().isoformat()
    }

@app.post("/run/{task_name}")
def run_task(task_name: str):
    if task_name not in ALLOWED_TASKS:
        return {"ok": False, "error": f"Tarefa nao permitida: {task_name}"}
    res = subprocess.run(ALLOWED_TASKS[task_name], shell=True, capture_output=True, text=True)
    return {
        "ok": res.returncode == 0,
        "task": task_name,
        "output": (res.stdout + "\n" + res.stderr).strip()[-3000:]
    }

@app.websocket("/ws")
async def websocket_endpoint(ws: WebSocket):
    await ws.accept()
    await ws.send_json({"event": "CONNECTED", "msg": "Ponte Termux <-> BUCKTJRA APP ativa!"})
    try:
        while True:
            data = await ws.receive_json()
            cmd = data.get("task", "status")
            if cmd in ALLOWED_TASKS:
                res = subprocess.run(ALLOWED_TASKS[cmd], shell=True, capture_output=True, text=True)
                await ws.send_json({
                    "event": "RESULT",
                    "task": cmd,
                    "ok": res.returncode == 0,
                    "output": (res.stdout + "\n" + res.stderr).strip()[-3000:]
                })
            else:
                await ws.send_json({"event": "ERROR", "msg": f"Comando desconhecido: {cmd}"})
    except WebSocketDisconnect:
        pass

if __name__ == "__main__":
    uvicorn.run(app, host="127.0.0.1", port=8765)
