#!/usr/bin/env bash
set -Eeuo pipefail

IMAGE_NAME="nrb-windows10"
CONTAINER_NAME="nrb-windows10"
DOCKERFILE="${DOCKERFILE:-Dockerfile-NRB-Windows10}"
ISO_FILE="${ISO_FILE:-windows.iso}"
DATA_DIR="${DATA_DIR:-$PWD/nrb-windows-data}"

echo "======================================"
echo "       NRB Windows 10 Installer"
echo "======================================"

if ! command -v docker >/dev/null 2>&1; then
  echo "[ERROR] Docker is not installed. Install Docker first, then rerun this script."
  exit 1
fi

if [ ! -f "$DOCKERFILE" ]; then
  echo "[ERROR] $DOCKERFILE not found."
  echo "Place the NRB Windows Dockerfile in this directory."
  exit 1
fi

if [ ! -f "$ISO_FILE" ]; then
  echo "[ERROR] Windows ISO not found: $ISO_FILE"
  echo "Place a Windows ISO you are licensed to use here, named windows.iso,"
  echo "or run: ISO_FILE=/full/path/to/windows.iso ./install-nrb-windows10.sh"
  exit 1
fi

mkdir -p "$DATA_DIR"

echo "[1/3] Building NRB Windows image..."
docker build -f "$DOCKERFILE" -t "$IMAGE_NAME" .

echo "[2/3] Removing an older NRB Windows container if present..."
docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true

echo "[3/3] Starting Windows VM container..."
RUN_ARGS=(
  -d
  --name "$CONTAINER_NAME"
  --restart unless-stopped
  -p 6080:6080
  -v "$DATA_DIR:/vm"
  -v "$ISO_FILE:/vm/windows.iso:ro"
  -e RAM=8192
  -e CPU=4
  -e DISK=80
  -e VNC_PASS="${VNC_PASS:-ChangeThisVNCPassword}"
)

if [ -e /dev/kvm ]; then
  RUN_ARGS+=(--device /dev/kvm:/dev/kvm)
  echo "[INFO] /dev/kvm found; requesting hardware acceleration."
else
  echo "[WARNING] /dev/kvm not found. QEMU will use slower software emulation."
fi

docker run "${RUN_ARGS[@]}" "$IMAGE_NAME"

echo
echo "======================================"
echo "NRB Windows VM container started."
echo "Open: http://YOUR-SERVER-IP:6080/vnc.html"
echo "VNC password: ${VNC_PASS:-ChangeThisVNCPassword}"
echo
echo "Logs:   docker logs -f $CONTAINER_NAME"
echo "Stop:   docker stop $CONTAINER_NAME"
echo "Start:  docker start $CONTAINER_NAME"
echo "Data:   $DATA_DIR"
echo "======================================"
echo "Windows setup runs inside the web console on first boot."
echo "After Windows is fully installed, create this marker in the"
echo "persistent data directory to boot from the installed disk:"
echo "  touch \"$DATA_DIR/windows-installed\""
