# Teknisi Checkup Service

Zero-install, modular Windows laptop diagnostic service delivered over LAN via Nginx Alpine (Docker/ZimaOS) and executed directly in memory using PowerShell (`irm ... | iex`).

Built for speed with a flat, lightweight WPF interface (no gradients, zero external dependencies).

---

## Features

* **All-in-One WPF GUI (`/checkup`)** — Flat dark UI (`ui/MainWindow.xaml`) loading every diagnostic module.
* **System Spec, WLAN & BitLocker (`/check/spec`)** — CPU, RAM, NVMe SMART, Model/SN, BIOS, Wi-Fi adapter/SSID/signal, and BitLocker encryption status.
* **Real Battery Health (`/check/battery`)** — Design capacity, full charge capacity, cycle count, health %, and wear % via `powercfg /batteryreport /xml`.
* **LCD Dead Pixel Test (`/check/lcd`)** — Fullscreen, borderless, TopMost solid-color cycler (`Space`/Click/`Right` to cycle, `ESC` to exit).
* **100% Keyboard Matrix Tester (`/check/kbd`)** — Full layout including F-row, alphanumeric (L/R modifiers), navigation/arrows, and numpad.
* **Audio & Mic Check (`/check/audio`)** — Stereo L/R speaker test and default capture device check.
* **Webcam Tester (`/check/cam`)** — Downloads your portable webcam executable over HTTP to `$env:TEMP`, runs it with `-Wait`, and cleans it up automatically on exit.

---

## Quick Usage (Client)

Run in **Windows PowerShell 5.1** (Administrator recommended for BitLocker & full hardware checks):

```powershell
# All-in-One GUI
irm http://teknisi.local/checkup | iex

# Individual Modules
irm http://teknisi.local/check/spec | iex
irm http://teknisi.local/check/battery | iex
irm http://teknisi.local/check/lcd | iex
irm http://teknisi.local/check/kbd | iex
irm http://teknisi.local/check/audio | iex
irm http://teknisi.local/check/cam | iex
```

---

## Repository Structure

```text
stc-check/
├── docker-compose.yml         # Nginx Alpine container config
├── nginx/
│   └── default.conf           # Extensionless URL routing -> .ps1
├── ui/
│   └── MainWindow.xaml        # Flat WPF UI layout
├── public/
│   ├── checkup.ps1            # All-in-One GUI entry point
│   ├── bin/
│   │   └── <CAM_EXE_NAME>     # Portable webcam tester (add later on ZimaOS)
│   └── check/
│       ├── spec.ps1
│       ├── battery.ps1
│       ├── lcd.ps1
│       ├── kbd.ps1
│       ├── audio.ps1
│       └── cam.ps1
├── .gitignore
├── .gitattributes
└── README.md
```

---

## Deployment (ZimaOS + Docker)

1. **Clone this repository** into `~/AppData/stc-check` on your ZimaOS host (`192.168.1.178`):

   ```bash
   git clone <REPO_URL> ~/AppData/stc-check
   cd ~/AppData/stc-check
   ```
2. **Start the container:**

   ```bash
   docker compose up -d
   ```
3. **Configure Local DNS** (AdGuard Home / router DNS rewrite) to point `teknisi.local` to `192.168.1.178`.
4. **(Optional) Add Webcam Tester:** Place your portable webcam executable at `public/bin/<CAM_EXE_NAME>` and update `$CamExeName` in `public/check/cam.ps1`.
