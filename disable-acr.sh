#!/bin/sh
# disable-acr.sh — Looking Glass v1.2.0
# Disables Automatic Content Recognition (Alphonso audio fingerprinting)
# Captain & Oz • https://github.com/richknowles/looking-glass
#
# What ACR does:
# - Captures 48kHz stereo PCM16 audio in 100ms samples
# - Converts ambient audio to fingerprints (NOT voice transcripts)
# - Matches against Alphonso ad database
# - Sends results to LG Ad Solutions
#
# Source: Gamers Nexus $70K investigation confirmed:
#   - Microphones record even when TV appears OFF
#   - Data recorded even when UNPLUGGED (stored locally, exfiltrated later)
#   - "We own the glass" — LG Ad Solutions president
#
# Usage: Run directly or add to webosbrew startup hook

ACRCONFIG="/tmp/acr.xml"
BACKUP="/tmp/acr.xml.backup"

# Check if ACR config exists
if [ ! -f "$ACRCONFIG" ]; then
    echo "[Looking Glass] ACR config not found at $ACRCONFIG"
    echo "[Looking Glass] ACR config may regenerate on Luna bus trigger"
    exit 0
fi

# Backup original (only if backup doesn't exist — preserve first state)
if [ ! -f "$BACKUP" ]; then
    cp "$ACRCONFIG" "$BACKUP"
    echo "[Looking Glass] Original ACR config backed up to $BACKUP"
fi

# Disable all capture and data transmission
sed -i \
    's/ACR_On="true"/ACR_On="false"/g; s/send_data="true"/send_data="false"/g; s/capture="true"/capture="false"/g' \
    "$ACRCONFIG"

# Verify
ACR=$(grep 'ACR_On="false"' "$ACRCONFIG" && echo "OK" || echo "FAILED")
SEND=$(grep 'send_data="false"' "$ACRCONFIG" && echo "OK" || echo "FAILED")

echo "[Looking Glass] ACR disabled: $ACR"
echo "[Looking Glass] Data send disabled: $SEND"

# Note: /tmp is ephemeral (wiped on reboot). Add this script to
# webosbrew startup hook to re-apply after every boot:
#   echo '/media/developer/disable-acr.sh' >> /path/to/startup.sh