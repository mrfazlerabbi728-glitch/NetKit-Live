# NetKit Live

**A live, animated network health dashboard that runs in your Windows terminal. One file, no install.**

> Tool created by **Fazle Rabbi**

NetKit Live is a single `.bat` file with an embedded PowerShell dashboard. Double-click it and you instantly see whether your problem is your **device, your router, your DNS, or your ISP**.

---

## Why use it?

When the internet feels slow or drops, it is hard to know who to blame. NetKit Live probes every hop in real time and tells you in plain language what is wrong and what to try next.

**Useful for:**

- Diagnosing "Wi-Fi connected but no internet" problems
- Checking if lag or buffering comes from your router, DNS or ISP
- Spotting packet loss and jitter before video calls, streaming or gaming
- Monitoring connection stability over hours and counting outages
- Collecting proof of downtime to show your ISP
- IT support, students and sysadmins who want a quick, zero-install tool

---

## Features

| Feature | What it does |
|---|---|
| Live path animation | Device -> Router -> Internet -> DNS, with animated packets and broken-link indicators |
| Latency graphs | Gateway, Internet (1.1.1.1) and Cloud (8.8.8.8) sparklines with min / avg / max |
| Jitter & packet loss | Rolling statistics over the recent window |
| DNS health check | Rotates through several hostnames and measures lookup time |
| Bandwidth monitor | Live download / upload speed, peaks, graphs and session traffic totals |
| Health score | 0-100 score with a letter grade (A+ to F) |
| Smart diagnosis | Plain-language problem description plus a suggested fix |
| Outage tracking | Outage count, total downtime, longest outage and availability % |
| Event log | Timestamped events: internet down/restored, latency spikes, DNS issues |
| Wi-Fi details | SSID and signal strength |
| Network info | Adapter, IPv4, MAC, gateway, DNS servers, link speed |
| Public IP / ISP | Optional, can be switched off |
| 5 color themes | Aurora, Matrix, Sunset, Ocean, Sakura |
| Sound alerts | Beep when the internet goes down (mutable) |
| Snapshot | Saves a text report of the current state to your Desktop |

---

## Requirements

- Windows 10 or 11
- Windows PowerShell 5.1 (built in)
- A terminal that supports ANSI colors (Windows Terminal or the default console on Windows 10/11)

No installation, no admin rights, no extra modules.

---

## How to run

1. Download `NetKitLive.bat`
2. Double-click it
3. Watch the intro, then the live dashboard starts

If Windows SmartScreen warns you, choose **More info -> Run anyway**. The file is plain text, so you can open it in Notepad and read every line before running it.

---

## Keyboard controls

| Key | Action |
|---|---|
| `Q` / `Esc` | Quit |
| `T` | Change theme |
| `P` | Pause / resume |
| `M` | Mute / unmute alerts |
| `R` | Reset statistics |
| `S` | Save snapshot to Desktop |

---

## Settings

Open the file in a text editor and edit the options near the top of the PowerShell section:

```powershell
$USE_PUBLIC_IP = $true     # $false = never contact ip-api.com
$CREDIT = ''               # your name, shown on the footer
$T_INET = '1.1.1.1'        # internet probe target
$T_CLOUD = '8.8.8.8'       # cloud probe target
$DNSHOSTS = @('google.com','cloudflare.com','microsoft.com','wikipedia.org')
```

---

## Privacy

- Everything runs locally on your PC.
- The only outside request is the optional public IP / ISP lookup to `ip-api.com`. Set `$USE_PUBLIC_IP = $false` to disable it completely.
- Pings go to the gateway, `1.1.1.1` and `8.8.8.8`; DNS tests resolve the hostnames listed above.
- Nothing is uploaded or stored, except the snapshot file you save yourself.

---

## Author

**Fazle Rabbi**
Creator of NetKit Live

Feedback, ideas and pull requests are welcome.

## License

MIT License. Free to use, modify and share. Please keep the credit.
