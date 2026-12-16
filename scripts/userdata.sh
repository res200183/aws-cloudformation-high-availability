#!/bin/bash
set -euxo pipefail

# Save installation logs
exec > >(tee /var/log/userdata.log) 2>&1

# Update packages and install Python
dnf install -y python3

# Create application directory
mkdir -p /opt/ha-webapp

# Create Python HTTP application
cat <<'PYTHON' > /opt/ha-webapp/app.py
from http.server import BaseHTTPRequestHandler, HTTPServer
import socket


class Handler(BaseHTTPRequestHandler):

    def do_GET(self):

        if self.path == "/health":
            self.send_response(200)
            self.send_header("Content-Type", "text/plain")
            self.end_headers()
            self.wfile.write(b"OK")

        elif self.path == "/":
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.end_headers()

            hostname = socket.gethostname()

            html = f"""
            <html>
                <head>
                    <title>Highly Available Web Application</title>
                </head>
                <body>
                    <h1>AWS Highly Available Web Application</h1>
                    <p>CloudFormation Nested Stacks Project</p>
                    <p>Served by EC2: {hostname}</p>
                </body>
            </html>
            """

            self.wfile.write(html.encode("utf-8"))

        else:
            self.send_response(404)
            self.end_headers()


HTTPServer(("0.0.0.0", 80), Handler).serve_forever()
PYTHON

# Create systemd service
cat <<'SERVICE' > /etc/systemd/system/ha-webapp.service
[Unit]
Description=Highly Available Web Application
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=/usr/bin/python3 /opt/ha-webapp/app.py
Restart=always
RestartSec=5
User=root

[Install]
WantedBy=multi-user.target
SERVICE

# Enable and start application
systemctl daemon-reload
systemctl enable --now ha-webapp.service

# Verify application is running
curl --fail --retry 5 --retry-delay 2 \
  http://127.0.0.1/health
