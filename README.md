# MTKClient (Linux)

A clean, self-bootstrapping Linux launcher for [MTKClient](https://github.com/bkerler/mtkclient) (v1.55) with a single entry script (`mtk.sh`) and an isolated Python environment.

## Repository Layout

```text
.
├── mtk.sh       # Self-bootstrapping launcher (GUI & CLI)
└── code/        # MTKClient source, GUI, loaders, payloads, and GPLv3 LICENSE
```

## Quick Start

```bash
git clone https://github.com/ineffablexd/mtkclient-linux.git
cd mtkclient-linux
chmod +x mtk.sh
./mtk.sh
```

On the first run, `mtk.sh`:
1. Creates an isolated virtual environment at `code/.venv` (using `uv` if installed, otherwise `python3 -m venv`).
2. Installs all required Python dependencies from `code/requirements.txt` (`pyusb`, `pycryptodome`, `colorama`, `shiboken6`, `pyside6`, `mock`, `wheel`).
3. Checks for `libusb-1.0` and prints your distro's install command if missing.
4. On Linux, offers a one-time `sudo` setup to install `/etc/udev/rules.d/52-mtk.rules` (for MediaTek `0e8d:*` and OPPO/Realme `22d9:0006` + `ttyACM*` with `ID_MM_DEVICE_IGNORE="1"`), adds your user to `dialout`/`plugdev`, and offers to temporarily stop `ModemManager` if active.

> **Note:** No Windows drivers (`UsbDk` / serial drivers) are required on Linux. The kernel's built-in `cdc_acm` and `libusb-1.0` handle USB communication. Only the one-time udev rule requires `sudo` so non-root users can access USB devices.

## Usage

- **Launch GUI:**
  ```bash
  ./mtk.sh
  ```
- **Run CLI commands** (arguments are forwarded to `code/mtk`):
  ```bash
  ./mtk.sh --help
  ./mtk.sh printgpt
  ./mtk.sh r <partition> <backup.img>
  ./mtk.sh w <partition> <image.img>
  ```
- **Re-run setup (venv + udev rules):**
  ```bash
  ./mtk.sh --setup
  ```

## System Requirements

- Linux with `python3` (and `python3-venv`, or `uv`)
- `libusb-1.0`:
  - Ubuntu/Debian: `sudo apt install libusb-1.0-0`
  - Fedora: `sudo dnf install libusb1`
  - Arch: `sudo pacman -S libusb`

## Credits & License

Based on [MTKClient](https://github.com/bkerler/mtkclient) by **Bjoern Kerler** with GUI by **Geert-Jan Kreileman**.
Licensed under the **GPLv3** — see [`code/LICENSE`](code/LICENSE).
