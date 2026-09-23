#!/bin/sh
# 🪞 Looking Glass Daemon — Background Spy Service Killer
# https://github.com/richknowles/looking-glass
#
# Runs lg-spy-killer.sh in a loop every 15 seconds with a double-tap kill.
# This exists because webOS does NOT have crond available, so the cron job
# in the README only works if crond happens to be running (it usually isn't).
#
# Deploy to /media/developer/lg-spy-daemon.sh (persists across reboots)
# Add to webosbrew startup script:
#   echo '/media/developer/lg-spy-daemon.sh &' >> /media/developer/apps/usr/palm/services/org.webosbrew.hbchannel.service/startup.sh
#
# Version: 1.2.0
# Captain & Oz — Not one step back 🪞

VERSION="1.2.0"
SCRIPT_DIR="$(dirname "$0")"
SPY_KILLER="${SCRIPT_DIR}/lg-spy-killer.sh"

# Verify lg-spy-killer.sh exists
if [ ! -x "$SPY_KILLER" ]; then
    echo "[!] lg-spy-killer.sh not found at $SPY_KILLER"
    exit 1
fi

echo "[*] Looking Glass Daemon v${VERSION} starting..."
echo "[*] Kill interval: 15 seconds (double-tap at 2s + 13s)"

while true; do
    # First kill pass
    "$SPY_KILLER"

    # Brief pause — let respawning services come back up
    sleep 2

    # Double-tap: kill them again immediately after respawn
    "$SPY_KILLER"

    # Wait for the rest of the cycle
    sleep 13
done