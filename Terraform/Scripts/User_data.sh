#!/bin/bash
set -e

# Install Python 3
apt-get update -y
apt-get install -y python3

# Write the API code
cat > /opt/app.py <<'PYEOF'
import http.server
import socketserver

PORT = 8080

class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == '/':
            self.send_response(200)
            self.send_header('Content-type', 'text/plain')
            self.end_headers()
            self.wfile.write(b'Hello from Python REST API!')
        elif self.path == '/health':
            self.send_response(200)
            self.send_header('Content-type', 'text/plain')
            self.end_headers()
            self.wfile.write(b'ok')
        else:
            self.send_response(404)
            self.end_headers()

if __name__ == '__main__':
    with socketserver.TCPServer(('', PORT), Handler) as httpd:
        print(f"Serving on port {PORT}")
        httpd.serve_forever()
PYEOF

# Create systemd service
cat > /etc/systemd/system/python-api.service <<'SYSEOF'
[Unit]
Description=Simple Python REST API
After=network.target

[Service]
ExecStart=/usr/bin/python3 /opt/app.py
Restart=always
User=root
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
SYSEOF

# Enable and start the service
systemctl daemon-reload
systemctl enable python-api.service
systemctl start python-api.service