#!/bin/bash

# Prometheus Node Exporter Installer for Ubuntu 24.04
# Installs latest stable Node Exporter manually using systemd

set -e

VERSION="1.11.1"
USER="node_exporter"
INSTALL_DIR="/usr/local/bin"
SERVICE_FILE="/etc/systemd/system/node_exporter.service"

echo "========================================"
echo " Prometheus Node Exporter Installation"
echo " Ubuntu 24.04"
echo "========================================"

# Detect architecture
ARCH=$(uname -m)

if [[ "$ARCH" == "x86_64" ]]; then
    PLATFORM="linux-amd64"
elif [[ "$ARCH" == "aarch64" ]]; then
    PLATFORM="linux-arm64"
else
    echo "Unsupported architecture: $ARCH"
    exit 1
fi

echo "Detected architecture: $ARCH"
echo "Using package: $PLATFORM"

cd /tmp

FILE="node_exporter-${VERSION}.${PLATFORM}.tar.gz"
FOLDER="node_exporter-${VERSION}.${PLATFORM}"

echo "Downloading Node Exporter v${VERSION}..."

wget -q --show-progress \
https://github.com/prometheus/node_exporter/releases/download/v${VERSION}/${FILE}

echo "Extracting package..."
tar -xvf ${FILE}

# Create dedicated system user if not exists
if ! id "$USER" &>/dev/null; then
    echo "Creating system user: $USER"
    sudo useradd --no-create-home --shell /bin/false $USER
else
    echo "User $USER already exists"
fi

echo "Installing binary..."
sudo cp ${FOLDER}/node_exporter ${INSTALL_DIR}/
sudo chown $USER:$USER ${INSTALL_DIR}/node_exporter
sudo chmod 755 ${INSTALL_DIR}/node_exporter

echo "Creating systemd service..."

sudo tee ${SERVICE_FILE} > /dev/null <<EOF
[Unit]
Description=Prometheus Node Exporter
Wants=network-online.target
After=network-online.target

[Service]
User=${USER}
Group=${USER}
Type=simple
ExecStart=${INSTALL_DIR}/node_exporter

[Install]
WantedBy=multi-user.target
EOF

echo "Reloading systemd..."
sudo systemctl daemon-reload

echo "Enabling Node Exporter..."
sudo systemctl enable node_exporter

echo "Starting Node Exporter..."
sudo systemctl start node_exporter

echo "========================================"
echo " Installation Complete"
echo "========================================"

echo "Checking service status..."
sudo systemctl status node_exporter --no-pager

echo ""
echo "Node Exporter should now be running on:"
echo "http://<your-server-ip>:9100/metrics"
echo ""
echo "Test locally with:"
echo "curl http://localhost:9100/metrics"
