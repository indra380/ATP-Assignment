import http.server
import socketserver
import os

# Default to 8081 to avoid common conflicts; override with PORT env var.
PORT = int(os.environ.get("PORT", "8081"))


class SimpleHandler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/" or self.path == "":
            self._send_response(200, b"Hello from the simple Python server")
        elif self.path == "/health":
            self._send_response(200, b"ok")
        else:
            self._send_response(404, b"not found")

    def log_message(self, format, *args):
        # Reduce noisy default logging; adjust if detailed logs are needed.
        return

    def _send_response(self, code, body: bytes):
        self.send_response(code)
        self.send_header("Content-Type", "text/plain")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


def run_server(port: int = PORT):
    class ReusableTCPServer(socketserver.TCPServer):
        allow_reuse_address = True

    with ReusableTCPServer(("", port), SimpleHandler) as httpd:
        print(f"Serving HTTP on port {port}")
        try:
            httpd.serve_forever()
        except KeyboardInterrupt:
            print("\nShutting down server...")
        finally:
            httpd.server_close()


if __name__ == "__main__":
    run_server()
