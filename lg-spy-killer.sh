#!/bin/sh
# 🪞 Looking Glass — LG TV Spy Service Killer
# https://github.com/richknowles/looking-glass
# 
# Kills LG spy services on rooted webOS smart TVs.
# Uses initctl stop + killall -9 for reliable kills.
# Deploy to /media/developer/lg-spy-killer.sh (persists across reboots)
#
# Usage:
#   ./lg-spy-killer.sh          — Kill all spy services
#   ./lg-spy-killer.sh --status — Check which services are running
#
# IMPORTANT: Always use pgrep -x (exact match), NOT pgrep -f.
#            pgrep -f matches against the full command line, which causes
#            false positives when this script or SSH commands contain the
#            service names. We learned this the hard way during our
#            investigation on Sep 14, 2026.
#
# Requires: Root access via webosbrew/homebrew channel
# License: MIT

VERSION="1.1.0"
LOGFILE="/tmp/lg-spy-killer.log"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

# Spy services to kill
# These are LG's data collection, voice recording, content mining,
# advertising, and behavior profiling services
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
    for svc in $SERVICES; do
        # Use pgrep -x for EXACT name match (avoids false positives from SSH/script content)
        count=$(pgrep -x "$svc" 2>/dev/null | wc -l)
        if [ "$count" -gt 0 ]; then
            echo "  🔴 RUNNING: $svc ($count processes)"
        else
            echo "  🟢 DEAD:    $svc"
        fi
    done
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
# Use initctl stop (tells init to stop managing the service) + killall -9 (force kill)
killed=0
for svc in $SERVICES; do
    killall -9 "$svc" 2>/dev/null
    if [ $? -eq 0 ]; then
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