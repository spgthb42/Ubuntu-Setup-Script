#!/bin/bash
# =============================================================================
# Creates systemd timer files for ubuntu-privacy-setup
# Run from the repo root before running setup.sh:
#   chmod +x create_systemd_files.sh
#   ./create_systemd_files.sh
# =============================================================================

mkdir -p systemd
echo "[*] Creating systemd timer files..."

# =============================================================================
# LYNIS — weekly security audit
# =============================================================================
cat > systemd/lynis.service << 'EOF'
[Unit]
Description=Lynis Weekly Security Audit
After=network.target

[Service]
Type=oneshot
User=root
ExecStart=/bin/bash -c '\
    LOGDIR="/home/$(logname)/logs"; \
    mkdir -p "$LOGDIR"; \
    LOGFILE="$LOGDIR/lynis_$(date +%%Y%%m%%d).log"; \
    PREV=$(ls -t "$LOGDIR"/lynis_*.log 2>/dev/null | head -2 | tail -1); \
    lynis audit system --cronjob > "$LOGFILE" 2>&1; \
    SCORE=$(grep "Hardening index" "$LOGFILE" | grep -oP "\d+" | head -1); \
    if [ -n "$PREV" ]; then \
        DIFF=$(diff "$PREV" "$LOGFILE" | wc -l); \
        MSG="Security audit complete. Score: ${SCORE}/100. $DIFF changes from last week."; \
    else \
        MSG="First security audit complete. Score: ${SCORE}/100. Check ~/logs/ for details."; \
    fi; \
    for U in $(loginctl list-users --no-legend | awk "{print \$2}"); do \
        UID_=$(id -u "$U" 2>/dev/null) || continue; \
        DBUS="unix:path=/run/user/$UID_/bus"; \
        sudo -u "$U" DISPLAY=:0 DBUS_SESSION_BUS_ADDRESS="$DBUS" \
            notify-send "Weekly Security Scan" "$MSG" --icon=security-high 2>/dev/null || true; \
    done'

[Install]
WantedBy=multi-user.target
EOF

cat > systemd/lynis.timer << 'EOF'
[Unit]
Description=Weekly Lynis Security Audit
Requires=lynis.service

[Timer]
OnCalendar=Sun *-*-* 02:00:00
RandomizedDelaySec=10min
Persistent=true

[Install]
WantedBy=timers.target
EOF

# =============================================================================
# CLAMAV — weekly virus scan
# =============================================================================
cat > systemd/clamav-scan.service << 'EOF'
[Unit]
Description=ClamAV Weekly Virus Scan
After=network.target clamav-freshclam.service

[Service]
Type=oneshot
User=root
ExecStart=/bin/bash -c '\
    LOGDIR="/home/$(logname)/logs"; \
    mkdir -p "$LOGDIR"; \
    LOGFILE="$LOGDIR/clamav_$(date +%%Y%%m%%d).log"; \
    clamscan -r --bell -i /home/$(logname) > "$LOGFILE" 2>&1; \
    INFECTED=$(grep "Infected files:" "$LOGFILE" | awk "{print \$3}"); \
    if [ "$INFECTED" != "0" ] && [ -n "$INFECTED" ]; then \
        MSG="⚠️ WARNING: $INFECTED infected file(s) found! Check ~/logs/ immediately."; \
        URGENCY="critical"; \
    else \
        MSG="Virus scan complete — no threats found."; \
        URGENCY="low"; \
    fi; \
    for U in $(loginctl list-users --no-legend | awk "{print \$2}"); do \
        UID_=$(id -u "$U" 2>/dev/null) || continue; \
        DBUS="unix:path=/run/user/$UID_/bus"; \
        sudo -u "$U" DISPLAY=:0 DBUS_SESSION_BUS_ADDRESS="$DBUS" \
            notify-send "Weekly Security Scan" "$MSG" --icon=security-high --urgency="$URGENCY" 2>/dev/null || true; \
    done'

[Install]
WantedBy=multi-user.target
EOF

cat > systemd/clamav-scan.timer << 'EOF'
[Unit]
Description=Weekly ClamAV Virus Scan
Requires=clamav-scan.service

[Timer]
OnCalendar=Sun *-*-* 02:30:00
RandomizedDelaySec=10min
Persistent=true

[Install]
WantedBy=timers.target
EOF

# =============================================================================
# RKHUNTER — weekly rootkit check
# =============================================================================
cat > systemd/rkhunter.service << 'EOF'
[Unit]
Description=rkhunter Weekly Rootkit Check
After=network.target

[Service]
Type=oneshot
User=root
ExecStart=/bin/bash -c '\
    LOGDIR="/home/$(logname)/logs"; \
    mkdir -p "$LOGDIR"; \
    LOGFILE="$LOGDIR/rkhunter_$(date +%%Y%%m%%d).log"; \
    rkhunter --check --skip-keypress --report-warnings-only > "$LOGFILE" 2>&1; \
    WARNINGS=$(wc -l < "$LOGFILE"); \
    if [ "$WARNINGS" -gt 0 ]; then \
        MSG="⚠️ Security check found $WARNINGS warning(s). Check ~/logs/ for details."; \
        URGENCY="normal"; \
    else \
        MSG="Rootkit check complete — nothing suspicious found."; \
        URGENCY="low"; \
    fi; \
    for U in $(loginctl list-users --no-legend | awk "{print \$2}"); do \
        UID_=$(id -u "$U" 2>/dev/null) || continue; \
        DBUS="unix:path=/run/user/$UID_/bus"; \
        sudo -u "$U" DISPLAY=:0 DBUS_SESSION_BUS_ADDRESS="$DBUS" \
            notify-send "Weekly Security Scan" "$MSG" --icon=security-high --urgency="$URGENCY" 2>/dev/null || true; \
    done'

[Install]
WantedBy=multi-user.target
EOF

cat > systemd/rkhunter.timer << 'EOF'
[Unit]
Description=Weekly rkhunter Rootkit Check
Requires=rkhunter.service

[Timer]
OnCalendar=Sun *-*-* 03:00:00
RandomizedDelaySec=10min
Persistent=true

[Install]
WantedBy=timers.target
EOF

# =============================================================================
# LOG CLEANUP — monthly
# =============================================================================
cat > systemd/log-cleanup.service << 'EOF'
[Unit]
Description=Monthly Security Log Cleanup

[Service]
Type=oneshot
ExecStart=/bin/bash -c '\
    for U in $(loginctl list-users --no-legend | awk "{print \$2}"); do \
        LOGDIR="/home/$U/logs"; \
        [ -d "$LOGDIR" ] && find "$LOGDIR" -name "*.log" -mtime +56 -delete || true; \
    done'

[Install]
WantedBy=multi-user.target
EOF

cat > systemd/log-cleanup.timer << 'EOF'
[Unit]
Description=Monthly Security Log Cleanup
Requires=log-cleanup.service

[Timer]
OnCalendar=*-*-01 05:00:00
RandomizedDelaySec=10min
Persistent=true

[Install]
WantedBy=timers.target
EOF

echo "[+] All systemd files created in ./systemd/"
echo "    Files: $(ls systemd/ | wc -l) total"
