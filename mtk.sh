#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CODE_DIR="$SCRIPT_DIR/code"
VENV_DIR="$CODE_DIR/.venv"
PYTHON="$VENV_DIR/bin/python"
UDEV_RULE="/etc/udev/rules.d/52-mtk.rules"
REQ_FILE="$CODE_DIR/requirements.txt"

if [[ ! -d "$CODE_DIR" ]]; then
    echo "Error: code directory not found at $CODE_DIR" >&2
    exit 1
fi

setup_venv() {
    echo "[setup] Creating isolated Python environment in $VENV_DIR..."
    if command -v uv >/dev/null 2>&1; then
        uv venv --python 3.12 "$VENV_DIR" || uv venv "$VENV_DIR"
        uv pip install --python "$PYTHON" -r "$REQ_FILE"
    elif command -v python3 >/dev/null 2>&1; then
        python3 -m venv "$VENV_DIR"
        "$PYTHON" -m pip install --upgrade pip
        "$PYTHON" -m pip install -r "$REQ_FILE"
    else
        echo "Error: python3 is required. Install Python 3 (and venv) first." >&2
        exit 1
    fi
    echo "[setup] Python dependencies installed."
}

check_libusb() {
    if ! "$PYTHON" -c "import usb.backend.libusb1; assert usb.backend.libusb1.get_backend() is not None" >/dev/null 2>&1; then
        echo "[warning] libusb-1.0 was not found on this system." >&2
        echo "  Ubuntu/Debian: sudo apt install libusb-1.0-0" >&2
        echo "  Fedora:        sudo dnf install libusb1" >&2
        echo "  Arch:          sudo pacman -S libusb" >&2
        return 1
    fi
    return 0
}

install_udev_rules() {
    echo "[setup] Installing MediaTek/OPPO udev rules to $UDEV_RULE (requires sudo)..."
    sudo tee "$UDEV_RULE" >/dev/null << 'EOF'
# MediaTek BROM & Preloader
SUBSYSTEM=="usb", ATTR{idVendor}=="0e8d", ATTR{idProduct}=="0003", MODE="0666", GROUP="plugdev", ENV{ID_MM_DEVICE_IGNORE}="1", ENV{ID_MM_PORT_IGNORE}="1"
SUBSYSTEM=="usb", ATTR{idVendor}=="0e8d", ATTR{idProduct}=="2000", MODE="0666", GROUP="plugdev", ENV{ID_MM_DEVICE_IGNORE}="1", ENV{ID_MM_PORT_IGNORE}="1"
SUBSYSTEM=="usb", ATTR{idVendor}=="0e8d", ATTR{idProduct}=="2001", MODE="0666", GROUP="plugdev", ENV{ID_MM_DEVICE_IGNORE}="1", ENV{ID_MM_PORT_IGNORE}="1"
SUBSYSTEM=="usb", ATTR{idVendor}=="0e8d", ATTR{idProduct}=="20ff", MODE="0666", GROUP="plugdev", ENV{ID_MM_DEVICE_IGNORE}="1", ENV{ID_MM_PORT_IGNORE}="1"
SUBSYSTEM=="usb", ATTR{idVendor}=="0e8d", ATTR{idProduct}=="6000", MODE="0666", GROUP="plugdev", ENV{ID_MM_DEVICE_IGNORE}="1", ENV{ID_MM_PORT_IGNORE}="1"
# OPPO / Realme Preloader
SUBSYSTEM=="usb", ATTR{idVendor}=="22d9", ATTR{idProduct}=="0006", MODE="0666", GROUP="plugdev", ENV{ID_MM_DEVICE_IGNORE}="1", ENV{ID_MM_PORT_IGNORE}="1"
# Serial ACM device nodes
SUBSYSTEM=="tty", ATTRS{idVendor}=="0e8d", MODE="0666", GROUP="dialout", ENV{ID_MM_DEVICE_IGNORE}="1", ENV{ID_MM_PORT_IGNORE}="1"
SUBSYSTEM=="tty", ATTRS{idVendor}=="22d9", MODE="0666", GROUP="dialout", ENV{ID_MM_DEVICE_IGNORE}="1", ENV{ID_MM_PORT_IGNORE}="1"
EOF
    sudo udevadm control --reload-rules
    sudo udevadm trigger
    sudo usermod -aG dialout,plugdev "$USER" || true
    echo "[setup] udev rules installed. Log out and back in once if group changes are needed."
}

check_linux_usb() {
    local force_setup="${1:-0}"
    if [[ "$(uname -s)" != "Linux" ]]; then
        return 0
    fi

    if [[ ! -f "$UDEV_RULE" || "$force_setup" -eq 1 ]]; then
        if [[ -t 0 ]]; then
            read -r -p "Install one-time Linux USB udev rules for MediaTek/OPPO devices? [Y/n] " ans
            if [[ -z "$ans" || "$ans" =~ ^[Yy]$ ]]; then
                install_udev_rules
            else
                echo "[warning] Skipping udev rules; non-root USB access may fail." >&2
            fi
        else
            echo "[warning] Missing $UDEV_RULE. Run './mtk.sh --setup' once in a terminal." >&2
        fi
    fi

    if command -v systemctl >/dev/null 2>&1 && systemctl is-active --quiet ModemManager 2>/dev/null; then
        echo "[warning] ModemManager is active and may interfere with MTK USB devices." >&2
        if [[ -t 0 ]]; then
            read -r -p "Temporarily stop ModemManager for this session? [y/N] " ans
            if [[ "$ans" =~ ^[Yy]$ ]]; then
                sudo systemctl stop ModemManager
                echo "[setup] ModemManager stopped."
            fi
        fi
    fi
}

FORCE_SETUP=0
if [[ "${1:-}" == "--setup" ]]; then
    FORCE_SETUP=1
    shift
fi

if [[ ! -x "$PYTHON" || "$FORCE_SETUP" -eq 1 ]]; then
    setup_venv
fi

if [[ "${1:-}" != "-h" && "${1:-}" != "--help" ]]; then
    check_libusb || true
    check_linux_usb "$FORCE_SETUP"
fi

if [[ "$FORCE_SETUP" -eq 1 && $# -eq 0 ]]; then
    echo "[setup] Ready. Run './mtk.sh' for GUI or './mtk.sh <command>' for CLI."
    exit 0
fi

cd "$CODE_DIR"

if [[ $# -eq 0 ]]; then
    exec "$PYTHON" mtk_gui
else
    exec "$PYTHON" mtk "$@"
fi
