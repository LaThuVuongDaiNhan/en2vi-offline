"""
argos_server.py - offline translation server for DichAnh.ahk (Argos Translate).

  py argos_server.py --install         download the en->vi language package (needs Internet once)
  pyw argos_server.py --port 5123      run the local server (started automatically by DichAnh.ahk)

Endpoints (127.0.0.1 only):
  GET  /health    -> {"ok": true}
  POST /translate -> body {"q": "..."}  returns {"translatedText": "..."}
  GET  /shutdown  -> stops the server
"""
import argparse
import json
import logging
import os
import sys
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

LOG_FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "argos_server.log")


def install(src, dst):
    import argostranslate.package as pkg

    print("Dang tai danh sach goi ngon ngu...")
    pkg.update_package_index()
    wanted = [p for p in pkg.get_available_packages() if p.from_code == src and p.to_code == dst]
    if not wanted:
        print(f"Khong tim thay goi dich {src} -> {dst} trong kho cua Argos.")
        return 1
    for p in wanted:
        print(f"Dang tai va cai goi: {p} (co the mat vai phut)...")
        pkg.install_from_path(p.download())
    print("Da cai xong goi dich", src, "->", dst)
    return 0


def serve(port, src, dst):
    logging.basicConfig(filename=LOG_FILE, level=logging.INFO,
                        format="%(asctime)s %(levelname)s %(message)s", encoding="utf-8")
    try:
        import argostranslate.translate as tr

        langs = tr.get_installed_languages()
        s = next((l for l in langs if l.code == src), None)
        d = next((l for l in langs if l.code == dst), None)
        translation = s.get_translation(d) if (s and d) else None
        if translation is None:
            logging.error("Chua cai goi %s -> %s. Hay chay cai_dat_offline.bat", src, dst)
            return 2
        translation.translate("Hello.")  # warm up: load model into memory once
    except Exception:
        logging.exception("Khong khoi dong duoc Argos Translate")
        return 3

    lock = threading.Lock()

    def translate_text(text):
        # translate line by line so line breaks are preserved
        out = []
        for line in text.split("\n"):
            out.append(translation.translate(line) if line.strip() else line)
        return "\n".join(out)

    class Handler(BaseHTTPRequestHandler):
        def _send(self, code, obj):
            body = json.dumps(obj, ensure_ascii=False).encode("utf-8")
            self.send_response(code)
            self.send_header("Content-Type", "application/json; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def do_GET(self):
            if self.path == "/health":
                self._send(200, {"ok": True})
            elif self.path == "/shutdown":
                self._send(200, {"ok": True})
                threading.Thread(target=server.shutdown, daemon=True).start()
            else:
                self._send(404, {"error": "not found"})

        def do_POST(self):
            if self.path != "/translate":
                self._send(404, {"error": "not found"})
                return
            try:
                n = int(self.headers.get("Content-Length", 0))
                data = json.loads(self.rfile.read(n).decode("utf-8"))
                with lock:
                    result = translate_text(str(data.get("q", "")))
                self._send(200, {"translatedText": result})
            except Exception as e:
                logging.exception("Loi khi dich")
                self._send(500, {"error": str(e)})

        def log_message(self, *args):
            pass

    try:
        server = ThreadingHTTPServer(("127.0.0.1", port), Handler)
    except OSError:
        logging.error("Cong %s dang duoc dung (co the server da chay roi).", port)
        return 4
    logging.info("San sang tai http://127.0.0.1:%s (%s -> %s)", port, src, dst)
    server.serve_forever()
    return 0


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--install", action="store_true")
    ap.add_argument("--port", type=int, default=5123)
    ap.add_argument("--from", dest="src", default="en")
    ap.add_argument("--to", dest="dst", default="vi")
    a = ap.parse_args()
    sys.exit(install(a.src, a.dst) if a.install else serve(a.port, a.src, a.dst))
