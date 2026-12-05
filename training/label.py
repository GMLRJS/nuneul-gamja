#!/usr/bin/env python3
"""변기 안쪽 상자 그리기 도구.

사용: python3 label.py  →  브라우저에서 http://localhost:8765 열림
frames/ 의 사진마다 상자를 그리면 frames/annotations.json (Create ML 형식)에 저장된다.
"""
import json
import os
import webbrowser
from http.server import HTTPServer, SimpleHTTPRequestHandler
from pathlib import Path

ROOT = Path(__file__).resolve().parent
FRAMES = ROOT / "frames"
ANN = FRAMES / "annotations.json"   # Create ML 학습용 (상자 있는 사진만)
STATE = FRAMES / "label_state.json"  # 도구용 (건너뛴 사진 포함 전체 기록)
PORT = 8765


def load_state():
    if STATE.exists():
        return json.loads(STATE.read_text())
    return {}


def write_files(state):
    STATE.write_text(json.dumps(state, ensure_ascii=False, indent=1))
    out = []
    for name in sorted(state):
        s = state[name]
        if s.get("skip") or not s.get("box"):
            continue
        x, y, w, h = s["box"]  # 왼쪽 위 기준 픽셀
        out.append({
            "image": name,
            "annotations": [{
                "label": "bowl",
                "coordinates": {"x": round(x + w / 2, 1), "y": round(y + h / 2, 1),
                                "width": round(w, 1), "height": round(h, 1)},
            }],
        })
    ANN.write_text(json.dumps(out, ensure_ascii=False, indent=1))
    return len(out)


class Handler(SimpleHTTPRequestHandler):
    def __init__(self, *a, **k):
        super().__init__(*a, directory=str(ROOT), **k)

    def log_message(self, *a):
        pass

    def _json(self, obj):
        body = json.dumps(obj, ensure_ascii=False).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path == "/":
            self.path = "/label.html"
        if self.path == "/api/list":
            names = sorted(p.name for p in FRAMES.glob("*.jpg"))
            return self._json({"images": names, "state": load_state()})
        return super().do_GET()

    def do_POST(self):
        if self.path != "/api/save":
            self.send_error(404)
            return
        n = int(self.headers.get("Content-Length", 0))
        item = json.loads(self.rfile.read(n))
        state = load_state()
        state[item["image"]] = {"box": item.get("box"), "skip": bool(item.get("skip"))}
        count = write_files(state)
        self._json({"ok": True, "labeled": count})


if __name__ == "__main__":
    os.chdir(ROOT)
    n = len(list(FRAMES.glob("*.jpg")))
    print(f"사진 {n}장. http://localhost:{PORT}  (끝내려면 Ctrl+C)")
    srv = HTTPServer(("127.0.0.1", PORT), Handler)
    webbrowser.open(f"http://localhost:{PORT}")
    srv.serve_forever()
