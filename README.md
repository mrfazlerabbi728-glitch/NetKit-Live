<h1 align="center">NetKit Live</h1>

<p align="center">
  <b>A live, animated network health dashboard for your Windows terminal.</b><br>
  One file. No install. No admin rights.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/platform-Windows%2010%2F11-0078D6?logo=windows&logoColor=white" alt="Platform">
  <img src="https://img.shields.io/badge/PowerShell-5.1-5391FE?logo=powershell&logoColor=white" alt="PowerShell">
  <img src="https://img.shields.io/badge/install-none-success" alt="No install">
  <img src="https://img.shields.io/badge/license-MIT-green" alt="License">
</p>

<p align="center">
  <img src="assets/start.gif" alt="NetKit Live startup animation" width="800">
</p>

<p align="center"><i>Created by <b>Fazle Rabbi</b></i></p>

---

## What is it?

NetKit Live is a single `.bat` file with an embedded PowerShell dashboard. Double-click it and you instantly see whether your problem is your **device, your router, your DNS, or your ISP**, in plain language, with a suggested fix.

## Preview

### Everything is working

<p align="center">
  <img src="assets/up.gif" alt="NetKit Live dashboard while the internet is up" width="800">
</p>

### Something is wrong

<p align="center">
  <img src="assets/down.gif" alt="NetKit Live dashboard detecting a problem" width="800">
</p>

---

## Why use it?

When the internet feels slow or drops, it is hard to know who to blame. NetKit Live probes every hop in real time and tells you what is wrong.

- Diagnose "Wi-Fi connected but no internet" problems
- Find out if lag or buffering comes from your router, DNS or ISP
- Spot packet loss and jitter before video calls, streaming or gaming
- Monitor connection stability for hours and count outages
- Collect proof of downtime to show your ISP
- A quick, zero-install tool for IT support, students and sysadmins

---

## Features

| | Feature | What it does |
|---|---|---|
| 📡 | **Live path animation** | Device -> Router -> Internet -> DNS with animated packets and broken-link indicators |
| ⏱ | **Latency graphs** | Gateway, Internet (1.1.1.1) and Cloud (8.8.8.8) sparklines with min / avg / max |
| 📉 | **Jitter & packet loss** | Rolling statistics over the recent window |
| 🌐 | **DNS health check** | Rotates through several hostnames and measures lookup time |
| 📊 | **Bandwidth monitor** | Live download / upload speed, peaks and graphs |
| 💯 | **Health score** | 0-100 score with a letter grade (A+ to F) |
| 🧠 | **Smart diagnosis** | Plain-language problem description with a suggested fix |
| 🚨 | **Outage tracking** | Outage count, total downtime, longest outage, availability % |
| 📝 | **Event log** | Timestamped events: internet down/restored, latency spikes, DNS issues |
| 📶 | **Wi-Fi details** | SSID and signal strength |
| 🖧 | **Network info** | Adapter, IPv4, MAC, gateway, DNS servers, link speed |
| 🌍 | **Public IP / ISP** | Optional, can be switched off |
| 🎨 | **5 color themes** | Aurora, Matrix, Sunset, Ocean, Sakura |
| 🔔 | **Sound alerts** | Beep when the internet goes down (mutable) |
| 📸 | **Snapshot** | Saves a text report of the current state to your Desktop |

---

## Quick start

1. Download `NetKitLive.bat`
2. Double-click it
3. Watch the intro, then the live dashboard starts

> If Windows SmartScreen shows a warning, choose **More info -> Run anyway**.
> The file is plain text, so you can open it in Notepad and read every line before running it.

### Requirements

- Windows 10 or 11
- Windows PowerShell 5.1 (built in)
- A terminal with ANSI color support (Windows Terminal or the default Windows 10/11 console)

---

## Keyboard controls

| Key | Action |
|:---:|---|
| `Q` / `Esc` | Quit |
| `T` | Change theme |
| `P` | Pause / resume |
| `M` | Mute / unmute alerts |
| `R` | Reset statistics |
| `S` | Save snapshot to Desktop |

---

## Settings

Open the file in a text editor and change the options near the top of the PowerShell section:

```powershell
$USE_PUBLIC_IP = $true     # $false = never contact ip-api.com
$CREDIT = ''               # your name, shown in the footer
$T_INET = '1.1.1.1'        # internet probe target
$T_CLOUD = '8.8.8.8'       # cloud probe target
$DNSHOSTS = @('google.com','cloudflare.com','microsoft.com','wikipedia.org')
```

---

## Privacy

- Everything runs locally on your PC.
- The only outside request is the optional public IP / ISP lookup to `ip-api.com`. Set `$USE_PUBLIC_IP = $false` to disable it completely.
- Pings go to your gateway, `1.1.1.1` and `8.8.8.8`. DNS tests resolve the hostnames listed in the settings.
- Nothing is uploaded or stored, except the snapshot file you choose to save.

---

## Project structure

```
NetKit-Live/
├── NetKitLive.bat
├── README.md
├── LICENSE
└── assets/
    ├── start.gif
    ├── up.gif
    └── down.gif
```

---

## Contributing

Ideas, bug reports and pull requests are welcome. Open an issue to start a discussion.

## Author

**Fazle Rabbi**, creator of NetKit Live.

If this tool helped you, please give the repo a ⭐ and share it.

## License

Released under the MIT License. Free to use, modify and share. Please keep the credit.
