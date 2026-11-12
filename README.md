# 🪞 Looking Glass

**Because you own the glass, not them.**

A privacy protection toolkit for rooted LG webOS smart TVs. Kills spy services, disables ACR (Automatic Content Recognition), and blocks telemetry domains.

---

## Why This Exists

On September 14, 2026, we investigated a rooted LG webOS TV and discovered **14 active spy services** running in the background, including:

- **ACR (Automatic Content Recognition)** powered by Alphonso — fingerprints audio at 48kHz stereo and sends data to third-party ad companies
- **Always-on microphone services** that record even when the TV appears off
- **Content mining** that analyzes what you watch
- **Remote logging** that exfiltrates data to LG servers
- **User behavior profiling** that tracks everything you do

This was confirmed by [Gamers Nexus's $70,000 investigation](https://www.youtube.com/watch?v=6IFVTcM28KA) which revealed:

- LG TVs capture plain text transcripts of voice conversations
- Microphones record even when TV appears OFF
- Data is recorded even when UNPLUGGED from network (stored locally, exfiltrated when reconnected)
- TVs crawl your entire network for other devices
- LG Ad Solutions president stated: **"We own the glass"**

Looking Glass fights back.

---

## What It Does

### 1. Spy Service Killer (`lg-spy-killer.sh`)
Kills 14 LG spy services that run in the background:

| Service | Purpose |
|---------|---------|
| `contentminer` | Mines your viewing content |
| `com.webos.service.microphone` | Always-on microphone |
| `voiceinput` | Voice capture |
| `voiceconductor` | Voice data orchestration |
| `admanager` | Ad tracking and targeting |
| `lg.thinqai.adapter` | LG AI data collection |
| `amazon-alexa-adapter` | Amazon Alexa integration |
| `uploadd` | Data upload to LG servers |
| `event-monitor` | User activity logging |
| `remotelogger` | Remote log exfiltration |
| `nlpmanager` | Natural language processing |
| `user-context-manager` | User behavior profiling |
| `network-input-service` | Network input capture |
| `nudge` | Push notification tracking |

### 2. ACR Disable Script (`disable-acr.sh`)
Disables Automatic Content Recognition (Alphonso audio fingerprinting):
- Sets `ACR_On="false"`
- Sets `send_data="false"`
- Disables audio and video capture
- Backs up original config before modifying
- Added to webosbrew startup hook (re-applies after every boot, since `/tmp` is ephemeral)

### 3. Hosts Blocklist (`lg-hosts-blocklist.txt`)
173+ LG telemetry domains blocked via `/etc/hosts`, including:
- Software update servers (prevents forced updates)
- ACR/analytics endpoints
- Regional LG data collection servers

### 4. Background Daemon (`lg-spy-daemon.sh`)
A persistent background process that kills spy services every 15 seconds:
- **Double-tap strategy:** Kill → 2s pause → kill again → 13s wait
- **No cron required:** webOS lacks `crond`, so the daemon approach is necessary
- **Survives respawns:** Even services with read-only init configs are killed repeatedly
- **Hosts blocklist synergy:** Services that respawn between kills can't phone home (173 domains blocked)

### 5. Investigation Report (`investigation-report.md`)
Full forensic findings from our September 14, 2026 investigation.

---

## Requirements

- **Rooted LG webOS TV** (via [webosbrew/homebrew channel](https://github.com/webosbrew/webos-homebrew-channel))
- **SSH access** to the TV
- **Root shell** available

---

## Installation

### Quick Install (SSH)

```bash
# Copy BOTH scripts to your TV
scp lg-spy-killer.sh root@<TV_IP>:/media/developer/lg-spy-killer.sh
scp lg-spy-daemon.sh root@<TV_IP>:/media/developer/lg-spy-daemon.sh

# Make them executable
ssh root@<TV_IP> "chmod +x /media/developer/lg-spy-killer.sh /media/developer/lg-spy-daemon.sh"

# Add daemon to webosbrew startup (runs on every boot)
ssh root@<TV_IP> "echo '/media/developer/lg-spy-daemon.sh &' >> /media/developer/apps/usr/palm/services/org.webosbrew.hbchannel.service/startup.sh"

# Run it now
ssh root@<TV_IP> "nohup /media/developer/lg-spy-daemon.sh > /dev/null 2>&1 &"
```

**Why the daemon instead of cron?**

webOS does not ship with `crond`. The `busybox` binary on LG TVs is compiled without cron support, so the traditional `crontab` approach silently fails — the job sits in the crontab file but never executes. The daemon (`lg-spy-daemon.sh`) runs as a persistent background process instead, killing spy services every 15 seconds with a double-tap strategy (kill → 2s pause → kill again → 13s wait).

**Legacy cron install (if your webOS build has crond):**

```bash
# Set up cron job (runs every 5 minutes)
ssh root@<TV_IP> "echo '*/5 * * * * /media/developer/lg-spy-killer.sh' > /var/spool/cron/crontabs/root"
```

### Disable ACR

```bash
# Copy and run the ACR disable script
scp disable-acr.sh root@<TV_IP>:/media/developer/disable-acr.sh
ssh root@<TV_IP> "chmod +x /media/developer/disable-acr.sh && /media/developer/disable-acr.sh"
```

### Apply Hosts Blocklist

```bash
# Copy the blocklist to your TV
scp lg-hosts-blocklist.txt root@<TV_IP>:/tmp/lg-hosts-blocklist.txt

# Append to /etc/hosts
ssh root@<TV_IP> "cat /tmp/lg-hosts-blocklist.txt >> /etc/hosts"

# Verify
ssh root@<TV_IP> "grep -c '0.0.0.0' /etc/hosts"
```

---

## Verification

After installation, verify services are dead:

```bash
ssh root@<TV_IP> "for svc in contentminer com.webos.service.microphone voiceinput voiceconductor admanager lg.thinqai.adapter amazon-alexa-adapter uploadd event-monitor remotelogger nlpmanager user-context-manager network-input-service nudge; do echo -n \"\$svc: \"; ps aux | grep \$svc | grep -v grep | wc -l; done"
```

All services should show `0` processes.

Check the kill log:
```bash
ssh root@<TV_IP> "cat /tmp/lg-spy-killer.log"
```

---

## How It Works

1. **On Boot:** webosbrew startup script runs `lg-spy-daemon.sh`, which starts the kill loop
2. **Every 15 Seconds:** Daemon runs `lg-spy-killer.sh` with a double-tap (kill → 2s → kill again)
3. **Network Level:** Hosts file blocks 173+ LG telemetry domains, preventing phone-home even if services briefly respawn
4. **ACR Disabled:** Audio/video fingerprinting turned off at the config level

**Note:** Some services (`user-context-manager`, `nudge`, `network-input-service`) have read-only init configs and will respawn. The daemon and hosts file ensure they can't collect or send data — they exist in a constant state of death and resurrection, unable to do anything useful.

---

## Known Limitations

- Requires root access (via webosbrew)
- `/etc/init` is read-only on webOS — can't permanently disable all services
- `/tmp` is wiped on reboot — logs don't persist
- **`crond` is not available on webOS** — the `busybox` binary is compiled without cron support, so the daemon script (`lg-spy-daemon.sh`) must be used instead
- Hosts file may be overwritten by LG updates (block updates with the hosts blocklist)
- This is a mitigation, not a complete solution — consider network-level blocking (Pi-hole, AdGuard)

---

## Advanced Techniques (In Development)

Based on research from Apple Siri and embedded systems security practices, we are developing the following techniques to achieve **permanent protection** on webOS's immutable filesystem:

### OverlayFS (Union Mounting)
Mount a writable "upper" directory (USB drive or writable partition) over the read-only root filesystem. This allows us to "replace" spy binaries without actually modifying the underlying read-only filesystem. Changes persist across reboots.

**Status:** Investigating kernel support on webOS (`zcat /proc/config.gz | grep OVERLAY_FS`)

### LD_PRELOAD Interception
Instead of killing spy services, inject a custom shared library via `LD_PRELOAD` that hooks `connect()` and `getaddrinfo()` calls. This blocks the services from reaching LG's hardcoded DNS servers (8.8.8.8, 8.8.4.4) while allowing them to "run" normally.

**Status:** In development

### Init Script Hijacking
Our devtmpfs unmount + systemctl kill technique is a form of init script hijacking. We are formalizing this into a proper boot script that runs BEFORE spy services initialize.

**Status:** Working prototype (`lg-spy-killer.sh`)

### Service Masking (systemd)
If webOS uses systemd, we can mask spy services by symlinking their unit files to `/dev/null`. If unit files are read-only, we can use bind mounts to overlay masked versions.

**Status:** Investigating init system (systemd vs SysVinit vs custom)

---

## Contributing

Contributions welcome. Please:
1. Test on your own rooted LG TV
2. Document what you find
3. Submit a PR with evidence

---

## Legal

This tool is provided for **educational and privacy protection purposes only**. It is designed to be used on **devices you own** to protect your privacy. We are not responsible for any misuse.

LG's own privacy policy acknowledges data collection. This tool simply helps you exercise your right to opt out on hardware you purchased and own.

---

## Credits

- **Investigation:** Captain & Oz (The Dynamic Duo)
- **Daemon Architecture:** Captain & Oz — solving the "no crond on webOS" problem with a persistent background kill loop
- **Inspired by:** [Gamers Nexus investigation](https://www.youtube.com/watch?v=6IFVTcM28KA)
- **Root access:** [webosbrew](https://github.com/webosbrew/webos-homebrew-channel)

---

*"We own the glass"? Not anymore, LG. This glass belongs to us.*

🪞 **Looking Glass** — Privacy is not a feature. It's a right.