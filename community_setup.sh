#!/bin/bash
# =============================================================================
# Ubuntu Privacy & Security Setup
# Community Edition
# =============================================================================
# A straightforward hardening script for Ubuntu desktop users who want
# better privacy and security without the complexity.
#
# What this does:
#   - Enables automatic security updates
#   - Hardens kernel network settings
#   - Configures a firewall (UFW)
#   - Sets up AppArmor (application sandboxing)
#   - Installs security scanning tools
#   - Hardens SSH
#   - Sets up Portmaster (application firewall)
#   - Installs Bitwarden password manager
#   - Sets up automated weekly security scans
#
# What this does NOT do:
#   - Install a VPN (see README for recommendations)
#   - Configure backups (see README for recommendations)
#   - Touch your personal files
#
# Run as your regular user (not root):
#   chmod +x setup.sh
#   ./setup.sh
# =============================================================================

set -euo pipefail

LOGFILE="$HOME/privacy-setup-$(date +%Y%m%d_%H%M%S).log"
exec > >(tee -a "$LOGFILE") 2>&1
echo "[*] Setup started at $(date)"
echo "[*] Log: $LOGFILE"
echo ""

# =============================================================================
# HELPER FUNCTIONS
# =============================================================================
info() { echo "[*] $1"; }
warn() { echo "[!] $1"; }
done_() { echo "[+] $1"; }

pause() {
    echo ""
    echo "------------------------------------------------------------"
    echo "  ACTION NEEDED: $1"
    echo "------------------------------------------------------------"
    echo "$2"
    echo ""
    read -rp "Press ENTER when done, or Ctrl+C to stop..."
    echo ""
}

# =============================================================================
# SECTION 1: SYSTEM UPDATE
# =============================================================================
info "Updating system packages..."
sudo apt update && sudo apt upgrade -y
sudo apt autoremove -y
done_ "System updated"

# =============================================================================
# SECTION 2: AUTOMATIC SECURITY UPDATES
# Keeps your system patched without you having to do anything
# =============================================================================
info "Setting up automatic security updates..."
sudo apt install -y unattended-upgrades apt-listchanges

sudo tee /etc/apt/apt.conf.d/50unattended-upgrades > /dev/null << 'EOF'
Unattended-Upgrade::Allowed-Origins {
    "${distro_id}:${distro_codename}-security";
    "${distro_id}ESMApps:${distro_codename}-apps-security";
    "${distro_id}ESM:${distro_codename}-infra-security";
};
Unattended-Upgrade::AutoFixInterruptedDpkg "true";
Unattended-Upgrade::MinimalSteps "true";
Unattended-Upgrade::Remove-Unused-Dependencies "true";
Unattended-Upgrade::Automatic-Reboot "false";
EOF

sudo tee /etc/apt/apt.conf.d/20auto-upgrades > /dev/null << 'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
APT::Periodic::AutocleanInterval "7";
EOF

sudo systemctl enable unattended-upgrades
sudo systemctl start unattended-upgrades
done_ "Automatic security updates enabled"

# =============================================================================
# SECTION 3: KERNEL HARDENING
# Tightens low-level network settings to reduce attack surface
# =============================================================================
info "Applying kernel hardening settings..."

sudo tee /etc/sysctl.d/99-privacy-hardening.conf > /dev/null << 'EOF'
# Disable IP forwarding (this is a desktop, not a router)
net.ipv4.ip_forward = 0
net.ipv6.conf.all.forwarding = 0

# Prevent IP spoofing
net.ipv4.conf.all.accept_source_route = 0
net.ipv4.conf.default.accept_source_route = 0
net.ipv4.conf.all.rp_filter = 1
net.ipv4.conf.default.rp_filter = 1

# Disable ICMP redirects (prevents routing table manipulation)
net.ipv4.conf.all.accept_redirects = 0
net.ipv4.conf.default.accept_redirects = 0
net.ipv6.conf.all.accept_redirects = 0
net.ipv4.conf.all.send_redirects = 0

# SYN flood protection
net.ipv4.tcp_syncookies = 1

# Log suspicious packets
net.ipv4.conf.all.log_martians = 1
net.ipv4.conf.default.log_martians = 1

# Ignore ICMP broadcast requests
net.ipv4.icmp_echo_ignore_broadcasts = 1
net.ipv4.icmp_ignore_bogus_error_responses = 1

# Hide kernel pointers from unprivileged users
kernel.kptr_restrict = 2
kernel.dmesg_restrict = 1

# Prevent core dumps from setuid programs
fs.suid_dumpable = 0

# Restrict process tracing
kernel.yama.ptrace_scope = 1

# Additional hardening
fs.protected_fifos = 2
kernel.perf_event_paranoid = 3
kernel.sysrq = 0
EOF

sudo sysctl -p /etc/sysctl.d/99-privacy-hardening.conf > /dev/null
done_ "Kernel hardening applied"

# =============================================================================
# SECTION 4: FIREWALL (UFW)
# Blocks unsolicited incoming connections
# =============================================================================
info "Configuring firewall..."
sudo apt install -y ufw

sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow ssh

sudo ufw --force enable
done_ "Firewall enabled — incoming connections blocked by default"

# =============================================================================
# SECTION 5: APPARMOR
# Sandboxes applications so they can only access what they need
# =============================================================================
info "Configuring AppArmor..."
sudo apt install -y apparmor-utils
sudo systemctl enable apparmor
sudo systemctl start apparmor

# Enforce any profiles currently in complain mode
sudo aa-enforce /usr/sbin/sssd 2>/dev/null || true
sudo aa-enforce /etc/apparmor.d/transmission 2>/dev/null || true

for profile in \
    /etc/apparmor.d/usr.lib.libreoffice.program.oosplash \
    /etc/apparmor.d/usr.lib.libreoffice.program.soffice.bin \
    /etc/apparmor.d/usr.lib.libreoffice.program.xpdfimport \
    /etc/apparmor.d/usr.lib.libreoffice.program.senddoc; do
    [ -f "$profile" ] && sudo aa-enforce "$profile" 2>/dev/null || true
done

done_ "AppArmor configured"

# =============================================================================
# SECTION 6: AUDIT LOGGING
# Keeps a record of important system events
# =============================================================================
info "Setting up audit logging..."
sudo apt install -y auditd audispd-plugins
sudo systemctl enable auditd
sudo systemctl start auditd

sudo tee /etc/audit/rules.d/privacy-hardening.rules > /dev/null << 'EOF'
# Track changes to user accounts and passwords
-w /etc/passwd -p wa -k identity
-w /etc/shadow -p wa -k identity
-w /etc/sudoers -p wa -k sudoers

# Track login events
-w /var/log/faillog -p wa -k logins
-w /var/log/lastlog -p wa -k logins

# Track privilege escalation
-w /bin/su -p x -k priv_esc
-w /usr/bin/sudo -p x -k priv_esc

# Track SSH configuration changes
-w /etc/ssh/sshd_config -p wa -k sshd

# Track kernel module changes
-w /sbin/insmod -p x -k modules
-w /sbin/rmmod -p x -k modules
-w /sbin/modprobe -p x -k modules
EOF

sudo augenrules --load > /dev/null
done_ "Audit logging configured"

# =============================================================================
# SECTION 7: SSH HARDENING
# Makes SSH more secure if you use it
# =============================================================================
info "Hardening SSH..."
sudo apt install -y openssh-server
sudo cp /etc/ssh/sshd_config /etc/ssh/sshd_config.bak

sudo tee /etc/ssh/sshd_config.d/hardening.conf > /dev/null << 'EOF'
# Disable root login over SSH
PermitRootLogin no

# Disconnect idle sessions after 15 minutes
ClientAliveInterval 300
ClientAliveCountMax 3

# Limit login attempts
MaxAuthTries 3

# Disable unused features
X11Forwarding no
AllowAgentForwarding no
EOF

sudo systemctl restart ssh 2>/dev/null || sudo systemctl restart sshd 2>/dev/null || true
done_ "SSH hardened"

# =============================================================================
# SECTION 8: FAIL2BAN
# Automatically blocks IPs that repeatedly fail to log in
# =============================================================================
info "Installing fail2ban..."
sudo apt install -y fail2ban

sudo tee /etc/fail2ban/jail.local > /dev/null << 'EOF'
[DEFAULT]
bantime  = 3600
findtime = 600
maxretry = 5
backend = systemd

[sshd]
enabled = true
port = ssh
logpath = %(sshd_log)s
maxretry = 3
EOF

sudo systemctl enable fail2ban
sudo systemctl start fail2ban
done_ "fail2ban installed and running"

# =============================================================================
# SECTION 9: SECURITY SCANNING TOOLS
# Weekly automated scans with desktop notifications
# =============================================================================
info "Installing security scanning tools..."

# ClamAV — virus scanner
sudo apt install -y clamav clamav-daemon
sudo systemctl enable clamav-freshclam
sudo systemctl start clamav-freshclam

# rkhunter — rootkit detector
sudo apt install -y rkhunter
sudo rkhunter --propupd > /dev/null 2>&1

# Auto-update rkhunter baseline after every apt upgrade
sudo tee /etc/apt/apt.conf.d/99rkhunter > /dev/null << 'EOF'
DPkg::Post-Invoke {
    "if [ -x /usr/bin/rkhunter ]; then /usr/bin/rkhunter --propupd; fi";
};
EOF

# Lynis — security auditing
sudo apt install -y lynis

done_ "Security scanning tools installed"

# =============================================================================
# SECTION 10: PORTMASTER
# Application firewall — see what your apps connect to and block unwanted traffic
# =============================================================================
info "Installing Portmaster..."

PORTMASTER_VER=$(curl -s https://api.github.com/repos/safing/portmaster/releases/latest \
    | grep tag_name | cut -d '"' -f4 | sed 's/v//')

if [ -n "$PORTMASTER_VER" ]; then
    curl -fsSLo /tmp/portmaster-installer.deb \
        "https://github.com/safing/portmaster/releases/download/v${PORTMASTER_VER}/portmaster-installer_${PORTMASTER_VER}_amd64.deb" \
        2>/dev/null || true

    if [ -f /tmp/portmaster-installer.deb ]; then
        sudo apt install -y /tmp/portmaster-installer.deb
        rm -f /tmp/portmaster-installer.deb
        done_ "Portmaster installed"
    else
        warn "Could not download Portmaster automatically"
        warn "Download manually from: https://safing.io/portmaster/"
    fi
else
    warn "Could not determine Portmaster version"
    warn "Download manually from: https://safing.io/portmaster/"
fi

# =============================================================================
# SECTION 11: TIMESHIFT
# System snapshots — roll back if something goes wrong
# =============================================================================
info "Installing Timeshift..."
sudo apt install -y timeshift
done_ "Timeshift installed"

pause "Set up Timeshift" \
"Timeshift takes snapshots of your system so you can roll back if something
goes wrong. Please configure it now:

1. Open Timeshift from your applications menu
2. Select snapshot type: RSYNC
3. Select where to save snapshots (your main drive is fine to start)
4. Set schedule: Daily, keep 3 snapshots
5. Click Finish

This only takes a few minutes and is very worthwhile."

# =============================================================================
# SECTION 12: FLATPAK APPS
# =============================================================================
info "Installing Flatpak and apps..."
sudo apt install -y flatpak
flatpak remote-add --if-not-exists flathub \
    https://dl.flathub.org/repo/flathub.flatpakrepo

# Bitwarden — password manager
flatpak install flathub com.bitwarden.desktop -y
done_ "Bitwarden installed"

# =============================================================================
# SECTION 13: SYSTEMD TIMERS
# Automated weekly security scans with desktop notifications
# =============================================================================
info "Installing automated security scan timers..."
mkdir -p "$HOME/logs"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TIMER_DIR="$SCRIPT_DIR/systemd"

if [ ! -d "$TIMER_DIR" ]; then
    warn "systemd/ directory not found — run create_systemd_files.sh first"
    warn "Skipping timer installation"
else
    for f in "$TIMER_DIR"/*.service "$TIMER_DIR"/*.timer; do
        sudo cp "$f" /etc/systemd/system/
    done

    sudo systemctl daemon-reload

    for timer in lynis clamav-scan rkhunter log-cleanup; do
        sudo systemctl enable --now "${timer}.timer" 2>/dev/null || true
    done

    done_ "Weekly security scan timers installed"
fi

# =============================================================================
# DONE
# =============================================================================
echo ""
echo "============================================================"
echo "  Setup complete! $(date)"
echo "  Log saved to: $LOGFILE"
echo "============================================================"
echo ""
echo "NEXT STEPS:"
echo ""
echo "  1. Open Firefox and follow the hardening guide in FIREFOX.md"
echo "     This is the most important next step for your privacy"
echo ""
echo "  2. Open Bitwarden and create a free account at bitwarden.com"
echo "     Start saving your passwords there"
echo ""
echo "  3. Consider a VPN — we recommend ProtonVPN (free tier available)"
echo "     protonvpn.com"
echo ""
echo "  4. Open Portmaster and review its settings"
echo "     It will show you what your apps are connecting to"
echo ""
echo "  5. Your weekly security scans are now automated"
echo "     You'll get a desktop notification each Sunday with results"
echo ""
echo "  If you have questions about anything, ask an AI assistant"
echo "  like Claude (claude.ai) or ChatGPT — they can explain"
echo "  anything in plain English."
echo ""
echo "  Optional: disable Avahi (mDNS) and CUPS (printing) if you"
echo "  don't have a printer or smart home devices."
echo "  See README.md for instructions."
echo ""
