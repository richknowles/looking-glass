#!/bin/sh
# 🪞 Looking Glass — LG TV Spy Service Killer
# https://github.com/richknowles/looking-glass
#
# Kills LG spy services on rooted webOS smart TVs.
# Uses devtmpfs unmount + /dev/null bind-mount for PERMANENT kills.
# Deploy to /media/developer/lg-spy-killer.sh (persists across reboots)
#
# v1.3.0 — Added /dev/null bind-mount for stubborn services that
#          survive devtmpfs unmount. Binary becomes /dev/null permanently.
#          systemd can't restart what isn't an executable.
#
# v1.3.1 — Long-name fix by Lucy (Dec 17, 2026): pgrep -x matches the
#          15-char truncated comm name, so services with longer names
#          (com.webos.service.microphone, lg.thinqai.adapter,
#          amazon-alexa-adapter, network-input-service) were never
#          matched, never killed, and reported DEAD while running.
#          Now matches the full /usr/sbin/ path with anchored pgrep -f.
#
# Usage:
#   ./lg-spy-killer.sh          — Kill all spy services
#   ./lg-spy-killer.sh --status — Check which services are running
#
# IMPORTANT: Use anchored pgrep -f "^/usr/sbin/$svc". pgrep -x misses
# names longer than 15 chars (comm truncation) — see v1.3.1 note above.
#
# Requires: Root access via webosbrew/homebrew channel
# License: MIT

VERSION="1.3.1"
LOGFILE="/tmp/lg-spy-killer.log"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

# Spy services to kill
SERVICES="
contentminer
com.webos.service.microphone
voiceinput
voiceconductor
admanager
lg.thinqai.adapter
amazon-alexa-adapter
uploadd
event-monitor
remotelogger
nlpmanager
user-context-manager
network-input-service
nudge
"

# Status check mode
if [ "$1" = "--status" ]; then
    echo "🪞 Looking Glass v${VERSION} — Service Status"
    echo "============================================="
    alive=0
    for svc in $SERVICES; do
        count=$(pgrep -f "^/usr/sbin/$svc" 2>/dev/null | wc -l)
        if [ "$count" -gt 0 ]; then
            echo "  🔴 RUNNING: $svc ($count processes)"
            alive=$((alive + 1))
        else
            echo "  🟢 DEAD:    $svc"
        fi
    done
    echo ""
    echo "Services alive: $alive/14"
    echo ""
    echo "ACR Status:"
    if [ -f /tmp/acr.xml ]; then
        acr_on=$(grep 'ACR_On="true"' /tmp/acr.xml 2>/dev/null)
        if [ -n "$acr_on" ]; then
            echo "  🔴 ACR is ENABLED"
        else
            echo "  🟢 ACR is DISABLED"
        fi
    else
        echo "  ⚪ ACR config not found"
    fi
    exit 0
fi

# Kill mode (default)
killed=0
for svc in $SERVICES; do
    # Step 1: Unmount devtmpfs overlay (removes anti-tamper shield)
    umount /usr/sbin/$svc 2>/dev/null

    # Step 2: Bind-mount /dev/null over the binary
    # This permanently replaces the executable with nothing —
    # systemd can't restart what isn't an executable.
    if [ -f /usr/sbin/$svc ]; then
        mount --bind /dev/null /usr/sbin/$svc 2>/dev/null
    fi

    # Step 3: Kill any running instance
    if pgrep -f "^/usr/sbin/$svc" > /dev/null 2>&1; then
        pkill -9 -f "^/usr/sbin/$svc" 2>/dev/null
        echo "[$TIMESTAMP] KILLED: $svc" >> "$LOGFILE"
        killed=$((killed + 1))
    fi
done

if [ $killed -gt 0 ]; then
    echo "[$TIMESTAMP] Total services killed: $killed" >> "$LOGFILE"
fi

# Keep log file small (last 100 lines)
if [ -f "$LOGFILE" ]; then
    tail -100 "$LOGFILE" > "$LOGFILE.tmp" 2>/dev/null
    mv "$LOGFILE.tmp" "$LOGFILE" 2>/dev/null
fi

exit 0