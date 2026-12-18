#!/bin/bash
# Runs once as root when Terraform creates the server
# templatefile() fills in the repo URL, port, database settings and admin key
# Setup logs go to /var/log/pundit-setup.log and API logs go to server.log
exec > /var/log/pundit-setup.log 2>&1
set -x

apt-get update -y
apt-get install -y git python3-venv python3-pip

# Clone the backend and install dependencies
cd /home/ubuntu
git clone ${repo_url} pundit-backend
cd pundit-backend
python3 -m venv venv
./venv/bin/pip install --upgrade pip
./venv/bin/pip install -r requirements.txt
chown -R ubuntu:ubuntu /home/ubuntu/pundit-backend

# App settings (only root can read and write)
cat > /etc/pundit.env <<EOF
DATABASE_URL=postgresql+psycopg2://${db_user}:${db_pwd}@${db_host}:${db_port}/${db_name}
ADMIN_KEY=${admin_key}
EOF
chmod 600 /etc/pundit.env

# Run the API as a service so it restarts after a crash or reboot
cat > /etc/systemd/system/pundit.service <<EOF
[Unit]
Description=PundIt API
After=network-online.target
Wants=network-online.target

[Service]
User=ubuntu
WorkingDirectory=/home/ubuntu/pundit-backend
EnvironmentFile=/etc/pundit.env
ExecStart=/home/ubuntu/pundit-backend/venv/bin/uvicorn app.main:app --host 0.0.0.0 --port ${app_port}
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now pundit
