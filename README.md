# Ubuntu Privacy & Security Setup

A simple, automated setup script that makes your Ubuntu computer more private
and secure. Run it once after a fresh install and it handles the hard parts for you.

---

## What does this do? (Plain English)

When you install Ubuntu, it comes with reasonable defaults — but there are many
small improvements that make a big difference for your privacy and security.
This script applies those improvements automatically.

Think of it like locking your doors and windows when you move into a new house.
The house is fine without it, but you're more protected with it.

**After running this script your computer will:**
- Install security updates automatically (you don't have to remember)
- Block programs from making connections they shouldn't
- Run weekly scans for malware and suspicious changes
- Log important system events in case something goes wrong
- Be significantly harder to break into remotely

**This script will NOT:**
- Delete any of your files
- Change how your computer looks or feels
- Install anything that slows your computer down noticeably
- Require you to enter passwords constantly

---

## Quick Start

Open a terminal and run these three commands:

```bash
git clone https://github.com/YOUR_USERNAME/ubuntu-privacy-setup.git
cd ubuntu-privacy-setup
chmod +x setup.sh create_systemd_files.sh && ./create_systemd_files.sh && ./setup.sh
```

The script will run for 5-10 minutes. It will pause once to ask you to set up
Timeshift (system snapshots). Follow the on-screen instructions.

---

## What gets installed

| What | Why it matters |
|------|---------------|
| **Automatic updates** | Security fixes applied without you doing anything |
| **UFW Firewall** | Blocks outside connections you didn't ask for |
| **AppArmor** | Keeps apps sandboxed so they can't access things they shouldn't |
| **Portmaster** | Shows you what your apps connect to — block anything suspicious |
| **fail2ban** | Automatically blocks repeated failed login attempts |
| **ClamAV** | Weekly virus scan |
| **rkhunter** | Weekly rootkit check |
| **Lynis** | Weekly security audit with plain-English recommendations |
| **Timeshift** | System snapshots so you can roll back if something breaks |
| **Bitwarden** | Free password manager — stop reusing passwords |

---

## After the script — Firefox Hardening

**See [FIREFOX.md](FIREFOX.md) for the full guide.** This is the most important
thing you can do after running the script. Your browser is where most privacy
exposure happens.

Quick summary:
1. Install **uBlock Origin** (blocks ads and trackers)
2. Install **Bitwarden** extension (password manager)
3. Install **LocalCDN** (privacy improvement)
4. Install **Firefox Multi-Account Containers** (isolates sites from each other)
5. Install **Facebook Container** (keeps Facebook from tracking you everywhere)
6. Enable **HTTPS-Only Mode** in Firefox settings
7. Enable **DNS over HTTPS** in Firefox settings

---

## Recommended extras (not installed automatically)

### VPN — ProtonVPN
A VPN hides your internet traffic from your ISP and anyone on your local network.
ProtonVPN has a free tier and is one of the most trusted providers.

- Download: [protonvpn.com](https://protonvpn.com)
- Free tier: Yes (limited servers, unlimited data)
- Also consider: ProtonMail (private email), ProtonDrive (private cloud storage)

### Password Manager — Bitwarden
Already installed by this script. Create a free account at [bitwarden.com](https://bitwarden.com).
Start saving every password there. Never reuse passwords.

### Backups
This script installs Timeshift for system snapshots, but you should also back
up your personal files (documents, photos, etc.).

Simple options:
- **External hard drive** — plug in, copy files, unplug
- **ProtonDrive** — end-to-end encrypted cloud storage
- **Vorta + Borg** — for technical users who want automated encrypted backups

---

## Optional: Disable Avahi and CUPS

**What are these?**
- **Avahi** — helps devices on your local network find each other (mDNS/Bonjour)
- **CUPS** — the printing service

**Should you disable them?**
- If you **don't have a printer** and **don't use smart home devices** → disable them
- If you **do have a printer or Chromecast/smart TV** → leave them enabled

**To disable** (run these commands in a terminal):
```bash
sudo systemctl stop avahi-daemon cups cups-browsed 2>/dev/null
sudo systemctl disable avahi-daemon cups cups-browsed 2>/dev/null
sudo systemctl mask avahi-daemon cups cups-browsed 2>/dev/null
```

**Why disable them?** They expose your device on the local network and have
historically had security vulnerabilities (the 2024 CUPS remote code execution
vulnerability is a well-known example). Disabling them reduces your attack surface.

**To re-enable printing** if you disable and then get a printer:
```bash
sudo systemctl unmask cups
sudo systemctl enable --now cups
```

---

## Your weekly automated scans

Every Sunday morning your computer will automatically run security scans and
send you a desktop notification with the results. You don't need to do anything.

If a scan finds something concerning, the notification will say so and tell you
to check `~/logs/` for details.

Scans run at:
- **2:00 AM** — Lynis security audit
- **2:30 AM** — ClamAV virus scan
- **3:00 AM** — rkhunter rootkit check

If your computer is off or asleep at these times, the scans run automatically
the next time it starts up.

---

## Getting help

**Not sure what something means? Ask an AI.**

Tools like [Claude](https://claude.ai) or [ChatGPT](https://chatgpt.com) are
excellent at explaining technical things in plain English. If you see a
notification you don't understand, or want to know what a command does before
running it, just paste it in and ask. This is one of the best ways to learn
and stay safe without needing a computer science degree.

Examples of things you can ask:
- "What does this error message mean?"
- "Is it safe to run this command?"
- "How do I know if my computer has been hacked?"
- "What should I do if Lynis found a warning?"

---

## Technical details

For those who want to understand exactly what this script does:

### Kernel hardening (sysctl)
Disables IP forwarding, source routing, and ICMP redirects. Enables SYN flood
protection and reverse path filtering. Restricts kernel pointer visibility and
process tracing. Applied via `/etc/sysctl.d/99-privacy-hardening.conf`.

### Firewall (UFW)
Default deny incoming, allow outgoing. SSH allowed. No outgoing restrictions —
this keeps things simple and compatible with all applications while still
blocking unsolicited inbound connections.

### AppArmor
Enforces existing complain-mode profiles. Ubuntu ships AppArmor enabled by
default — this script ensures profiles are enforcing rather than just logging.

### auditd
Basic ruleset covering identity changes (passwd, shadow, sudoers), login events,
privilege escalation, SSH config changes, and kernel module loading. Logs to
`/var/log/audit/audit.log`.

### SSH hardening
Disables root login, sets idle timeout (15 minutes), limits auth attempts to 3.
Password authentication left enabled — disable manually once SSH keys are set up.
Config in `/etc/ssh/sshd_config.d/hardening.conf`.

### fail2ban
Bans IPs for 1 hour after 3 failed SSH attempts within 10 minutes.

### rkhunter
Baseline set on install. Auto-updates after every `apt upgrade` via
post-invoke hook. Weekly check via systemd timer.

### Portmaster
Application-level firewall from Safing (Austria). Open source. Monitors all
outgoing connections per application. Default allow with filter lists for
known malicious domains. Note: backed by a small team — monitor for project
continuity. Alternative: OpenSnitch for advanced users wanting granular control.

### Systemd timers
All timers use `Persistent=true` (run on next boot if missed) and
`RandomizedDelaySec=10min` (staggered to avoid resource competition).
Notifications via `notify-send` — only appear when logged into a desktop session.

---

## Lynis hardening score

After running this script, your Lynis hardening index should be approximately
65-70/100. This is a significant improvement over a default Ubuntu install (~45).

To check your current score:
```bash
sudo lynis audit system 2>/dev/null | grep "Hardening index"
```

To improve further, run `sudo lynis audit system` and review the suggestions.
Ask an AI to explain any suggestion you don't understand.

---

## Contributing

Found a bug or have a suggestion? Open an issue or pull request.
This is a community project — improvements from community members are welcome.
