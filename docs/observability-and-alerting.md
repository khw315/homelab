# Observability & Alerting Architecture

Telemetry and operational notifications are split across lightweight, low-overhead tools tuned for an 11 GiB Home Server and 2 GiB Cloud Edge VPS.

---

## Signal Routing Topology

> Interactive data-flow viewer (Archify): [diagrams/interactive/observability-dataflow.html](diagrams/interactive/observability-dataflow.html)

```mermaid
flowchart LR
    subgraph Sources["Telemetry & Event Sources"]
        BA1["Beszel Agent (Home Server + SMART)"]
        BA2["Beszel Agent (Cloud Edge VPS)"]
        FR["Frigate NVR (AI Detection)"]
        QBT["qBittorrent Hooks (qbt-lib.sh)"]
        R2B["R2 Backup / Restore Scripts"]
        MTB["MikroTik RouterOS API"]
        VNS["vnstati (Daily/Weekly/Monthly)"]
        UPD["Host Update Checker"]
        MWD["Mailserver Health Watchdog"]
    end

    subgraph Channels["Dashboards & Alert Channels"]
        BH["Beszel Hub (monitoring.example.com)"]
        NTFY["Ntfy Push Server (ntfy.example.com)"]
        TG["Telegram Bot Alerts"]
    end

    BA1 --> BH
    BA2 --> BH
    FR -->|"frigate-notify"| NTFY
    QBT -->|"HTTP POST + Token"| NTFY
    R2B -->|"Bot API"| TG
    MTB -->|"mikrotik-telegram-bot"| TG
    VNS -->|"Bandwidth Graphs"| TG
    UPD -->|"Pending Updates"| TG
    MWD -->|"Degraded Container Alert"| TG
```

---

## Components

| Signal Type | Collector / Script | Destination | Cadence / Trigger |
|---|---|---|---|
| **Host CPU, RAM, Disk, Temp, SMART** | `beszel-agent.service` (Home Server `CAP_SYS_RAWIO` + VPS) | Beszel Hub (`stacks/beszel/`) | Real-time (5–15s) |
| **CCTV Object Detection** | Frigate NVR → `frigate-notify` | Ntfy (`stacks/ntfy/`) | Event-driven (with snapshot) |
| **Torrent Lifecycle & HnR** | `platform/home-server/scripts/qbt-lib.sh` & hooks | Ntfy (with `ntfy.sh` fallback) | On torrent add / complete |
| **R2 Disaster Recovery** | `platform/home-server/backup/backup.sh` & `restore.sh` | Telegram Bot | Per backup/restore run (size, status, errors) |
| **Router Telemetry & Control** | `stacks/mikrotik-telegram-bot/` (RouterOS API `:8728`) | Telegram Bot | On-demand & alerts |
| **Bandwidth Reports** | `platform/home-server/scripts/vnstati-*.sh` | Telegram Bot | Daily / Weekly / Monthly |
| **Mail Stack Health** | `infrastructure/mail/scripts/health-watchdog.sh` | Telegram / Logs | Periodic health checks |
| **Container Updates** | `stacks/watchtower/` | Logs / Notifications | Scheduled checks |

## Security & Host Audit Alerting

- **CrowdSec Alerting (Telegram)**: Central LAPI on `vps-edge` uses the `http_default` notification plugin (`infrastructure/vps/crowdsec/notifications/http.yaml.example`) to push real-time ban alerts (IP, country, scenario, source node, duration, CTI link) from all three nodes to Telegram.
- **SSH Login Notifications (Telegram)**: All three Linux nodes invoke `/usr/local/sbin/ssh-telegram-notify.sh` asynchronously via `/etc/pam.d/sshd` (`pam_exec`) on `open_session`.
- **Kernel Auditing & Compliance**: `auditd` logs interactive/root command executions (`ssh_commands`, `root_commands`) and sensitive config changes; `lynis` (`lynis.timer`) tracks host hardening posture across `vps-edge` (`71`), `vps-secondary` (`70`), and `home-server` (`65`).
