import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

class TermuxBridgeStatus {
  const TermuxBridgeStatus({required this.termuxInstalled, required this.bridgeOnline});
  final bool termuxInstalled;
  final bool bridgeOnline;
  bool get ready => termuxInstalled && bridgeOnline;
}

class TermuxBridgeService {
  static const String baseUrl = 'http://127.0.0.1:8765';
  static const MethodChannel _checkChannel = MethodChannel('bucktjra/termux_check');
  static const MethodChannel _bridgeChannel = MethodChannel('com.bucktjra.app/termux_bridge');

  Future<bool> isTermuxInstalled() async {
    try {
      return await _checkChannel.invokeMethod<bool>('isTermuxInstalled') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> isOnline() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/health')).timeout(const Duration(seconds: 3));
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  Future<TermuxBridgeStatus> checkStatus() async {
    final installed = await isTermuxInstalled();
    final online = await isOnline();
    return TermuxBridgeStatus(termuxInstalled: installed, bridgeOnline: online);
  }

  Future<void> autoStart() async {
    if (await isOnline()) return;
    try {
      await _bridgeChannel.invokeMethod<bool>('startTermuxBridge');
    } on PlatformException {
      // Termux may be absent or RUN_COMMAND permission may be disabled.
    } on MissingPluginException {
      // Keep non-Android platforms functional.
    }
  }

  Future<String> runTask(String task) async {
    const allowed = {'status', 'git_sync', 'arch_map', 'self_heal'};
    if (!allowed.contains(task)) throw ArgumentError.value(task, 'task', 'Tarefa não permitida.');
    final response = await http.post(
      Uri.parse('$baseUrl/run/$task'),
      headers: {'Content-Type': 'application/json'},
    ).timeout(const Duration(seconds: 45));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw http.ClientException('Ponte respondeu HTTP ' + response.statusCode.toString() + ': ' + response.body);
    }
    return response.body;
  }

  static const String setupScript = r'''pkg install -y python git
if [ ! -d "$HOME/BUCKTJRA-APP/.git" ]; then
  git clone https://github.com/JEFFERSON99151/BUCKTJRA-APP.git "$HOME/BUCKTJRA-APP"
fi
cd "$HOME/BUCKTJRA-APP" && git pull --ff-only origin main
cat > "$HOME/BUCKTJRA-APP/termux_bridge.py" <<'PY'
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from datetime import datetime, timezone
import json
import subprocess
from pathlib import Path

HOST, PORT = "127.0.0.1", 8765
ROOT = Path.home() / "BUCKTJRA-APP"
TASKS = {
    "status": ["bash", "-lc", "cd ~/BUCKTJRA-APP && git status -s && git log -n 3 --oneline"],
    "git_sync": ["bash", "-lc", "cd ~/BUCKTJRA-APP && git pull --ff-only origin main"],
    "arch_map": ["bash", "-lc", "cd ~/BUCKTJRA-APP && test -f ARCHITECTURE_MAP.md && echo 'ARCHITECTURE_MAP.md encontrado'"],
    "self_heal": ["bash", "-lc", "cd ~/BUCKTJRA-APP && git status --short"],
}
class Handler(BaseHTTPRequestHandler):
    def send_json(self, code, payload):
        body = json.dumps(payload).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Access-Control-Allow-Origin", "*")
        self.end_headers()
        self.wfile.write(body)
    def do_GET(self):
        if self.path == "/health":
            return self.send_json(200, {"status":"ONLINE","service":"BUCKTJRA Termux Bridge","port":PORT,"time":datetime.now(timezone.utc).isoformat()})
        self.send_json(404, {"ok":False,"error":"not_found"})
    def do_POST(self):
        if self.path == "/reload":
            return self.send_json(200, {"ok":True,"message":"Reload solicitado; reinicie widgets estáticos no app."})
        if self.path.startswith("/run/"):
            task = self.path.rsplit("/", 1)[-1]
            command = TASKS.get(task)
            if command is None:
                return self.send_json(404, {"ok":False,"error":"task_not_allowed"})
            try:
                result = subprocess.run(command, cwd=str(ROOT), capture_output=True, text=True, timeout=90, check=False)
                return self.send_json(200, {"ok":result.returncode == 0,"task":task,"output":(result.stdout + "\n" + result.stderr)[-5000:]})
            except subprocess.TimeoutExpired:
                return self.send_json(504, {"ok":False,"error":"task_timeout"})
        self.send_json(404, {"ok":False,"error":"not_found"})
    def log_message(self, fmt, *args):
        print("[BUCKTJRA-BRIDGE]", fmt % args)
if __name__ == "__main__":
    print(f"BUCKTJRA bridge listening on http://{HOST}:{PORT}")
    ThreadingHTTPServer((HOST, PORT), Handler).serve_forever()
PY
python3 "$HOME/BUCKTJRA-APP/termux_bridge.py"''';
}