# 🔐 LAB — The Security Shed's Guided Pentest Toolkit

> **SMARTER THAN THE LOCK.**

A mouse-clickable, guided command center for Kali Linux. Pick a mission from the menu — Metasploit listeners, phishing templates, Wi-Fi attacks, password cracking, proxying, trace-cleaning — and it walks you through it: asks for your details once, sets up the listeners/servers/ports for you, launches the tool, and tells you the next step.

Built for the [Security Shed](https://www.youtube.com/@thesecurityshed) lab. **For education and testing YOUR OWN systems only.**

---

## ✨ What it does

| # | Mission | What it sets up for you |
|---|---------|------------------------|
| 1–2 | Metasploit listener / port scan | handler `.rc`, payload options, tmux pane launch |
| 3 | Wifite | interface selection, auto-install |
| 4, 17 | Phishing harvester + template library | credential-logging server, Microsoft/Google/Wi-Fi portal templates |
| 5 | Aircrack suite | monitor flip, channel/BSSID capture, kick + crack commands |
| 6–8 | Hydra / SQLMap / Gobuster | target, service, wordlist prompts → launched |
| 9 | Netcat listener | one-command listener |
| 10 | **CLEAN TRACES** | wipes shell history, tmux scrollback, recent files, auth/sys logs |
| 11 | **PROXIES** | tor + proxychains + MAC shuffle, one key |
| 12 | **CONFIG** | set your defaults ONCE (IP, port, interface, wordlist) — reused everywhere |
| 13–16 | nmap / tshark / john-hashcat / nikto | guided scan + crack flows |
| 18 | Payload builder | msfvenom guided (linux/windows/android/mac) |
| 19 | Tool installer | apt search + install |
| 20 | Wordlist builder | base words + common mutations |
| 21 | SSH tunnels | local / remote / socks forwards |
| 22 | Bettercap | ARP-spoof session setup |
| 23 | **HACK A DEVICE** | full guided flow: payload → listener → meterpreter session |
| 24 | **CLONE A SITE** | clones any page, rewrites its form to your local harvester, serves it |

## 🖱️ Clickable

The menu is a `dialog` TUI docked at the **bottom of the terminal** — click any option with the mouse (tmux mouse mode on) or use the arrow keys.

## 🚀 Install

```bash
# deps (Kali)
sudo apt install -y dialog tmux xterm macchanger tor proxychains4

# install the lab
git clone https://github.com/YOUR-USERNAME/lab.git ~/lab-toolkit
mkdir -p ~/bin
cp ~/lab-toolkit/bin/lab ~/lab-toolkit/bin/lab-menu ~/lab-toolkit/bin/lab-lock ~/bin/
cp ~/lab-toolkit/xterm_launch.sh ~/
cp ~/lab-toolkit/.tmux.conf ~/ 2>/dev/null || true
cp ~/lab-toolkit/.Xresources ~/ 2>/dev/null || true

# go
lab            # opens the styled lab terminals
lab menu       # opens the lab + the guided menu
lab status     # interfaces + tailnet status
lab clean      # kills stray attack processes
lab reset      # restores networking (NetworkManager etc.)
```

## ⚙️ Set your defaults once

`lab menu` → **CONFIG → SET DEFAULTS ONCE** — enter your IP, port, interface and wordlist. They're saved to `~/.lab_config` and every option pre-fills from then on.

## 🧹 Clean traces

Option **10** wipes shell history, tmux scrollback, recently-used files, auth/sys logs and lab artifacts on the box you run it on. Your opsec hygiene.

## 🧅 Proxying

Option **11** installs/starts tor, configures proxychains to route through it (`socks5 127.0.0.1 9050`), and can shuffle your interface MAC:
```bash
proxychains4 curl ifconfig.me   # check your tor exit IP
proxychains4 nmap -sT TARGET    # scan through tor
sudo macchanger -r wlan1        # randomize any interface
```

## 🧰 Layout

```
lab/                 # the lab
├── bin/
│   ├── lab          # one-command lab control (setup/status/clean/reset/menu)
│   ├── lab-menu     # the guided, clickable toolkit
│   └── lab-lock     # guardian: keeps the lab panes alive + pinned
├── xterm_launch.sh  # styled terminal launcher (setsid/nohup, 9pt 90-col)
├── .tmux.conf       # tmux: mouse on, styled status bar, copyright footer
└── .Xresources      # xterm styling
```

## 🧯 Ethical line

This toolkit is for **your own lab, your own devices, and written-permission testing only**. Phishing templates clone test pages; Wi-Fi attacks target your own access point; the hack-a-device flow carries a permission warning. Offensive capability is defensive knowledge — use it like the lock it is.

## 📺

The lab behind [The Security Shed](https://www.youtube.com/@thesecurityshed) — Wi-Fi cracking, OSINT and more, filmed live.
