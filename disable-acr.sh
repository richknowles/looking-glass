#!/bin/sh
# 🪞 Looking Glass — ACR Disable Script
# https://github.com/looking-glass
#
# Disables Automatic Content Recognition (ACR) on rooted LG webOS smart TVs.
# ACR fingerprints audio/video content and sends data to third-party ad companies.
#
# What ACR does (from our investigation):
#   - ACRSolution="ALPHONSO" — uses Alphonso for audio fingerprinting
#   - Audio capture at 48kHz, stereo, 100ms samples, PCM16 format
#   - Converts audio fingerprints to ad targeting data
#   - Sends data to LG Ad Solutions servers
#
# Requires: Root access via webosbrew/homebrew channel
# License: MIT

VERSION="1.0.0"
ACR_CONFIG="/tmp/acr.xml"
BACKUP="/tmp/acr.xml.original"

echo "🪞 Looking Glass v${VERSION} — ACR Disable"
echo "==========================================="

# Check if ACR config exists
if [ ! -f "$ACR_CONFIG" ]; then
    echo "❌ ACR config not found at $ACR_CONFIG"
    echo "   ACR may not be running on this model."
    exit 1
fi

# Backup original config
if [ ! -f "$BACKUP" ]; then
    cp "$ACR_CONFIG" "$BACKUP"
    echo "📁 Original config backed up to $BACKUP"
fi

# Show current status
echo ""
echo "Current ACR Status:"
grep -E 'ACR_On|send_data|capture=' "$ACR_CONFIG" | head -5
echo ""

# Disable ACR
echo "🔧 Disabling ACR..."

# Use sed to modify the XML config
sed -i \
    -e 's/ACR_On="true"/ACR_On="false"/g' \
    -e 's/send_data="true"/send_data="false"/g' \
    -e 's/audio capture="true"/audio capture="false"/g' \
    -e 's/video capture="true"/video capture="false"/g' \
    -e 's/lgchannels capture="true"/lgchannels capture="false"/g' \
    "$ACR_CONFIG"

# Verify changes
echo ""
echo "New ACR Status:"
grep -E 'ACR_On|send_data|capture=' "$ACR_CONFIG" | head -5
echo ""

# Check if changes were applied
acr_on=$(grep 'ACR_On="true"' "$ACR_CONFIG" 2>/dev/null)
send_data=$(grep 'send_data="true"' "$ACR_CONFIG" 2>/dev/null)

if [ -z "$acr_on" ] && [ -z "$send_data" ]; then
    echo "✅ ACR has been DISABLED"
    echo ""
    echo "What this stops:"
    echo "  • Audio fingerprinting (48kHz stereo capture)"
    echo "  • Content recognition data collection"
    echo "  • Data transmission to Alphonso/LG Ad Solutions"
    echo ""
    echo "⚠️  Note: ACR config resets on reboot."
    echo "   Add this script to webosbrew startup to disable ACR on every boot:"
    echo "   echo '/media/developer/disable-acr.sh' >> /media/developer/apps/usr/palm/services/org.webosbrew.hbchannel.service/startup.sh"
else
    echo "❌ Failed to disable ACR. Check file permissions."
    exit 1
fi

exit 0