# Productivity, Dev & Personal Cloud Services

| Service | Stack | Database / Backing | Exposure | Purpose |
|---|---|---|---|---|
| **Gitea** | [stacks/gitea/](../stacks/gitea/) | PostgreSQL 16 | Tier 1 (VPS + WG) | Rootless self-hosted Git server (HTTPS + SSH) |
| **Vaultwarden** | [stacks/vaultwarden/](../stacks/vaultwarden/) | SQLite / Volume | Tier 2 (CF Tunnel) | Bitwarden-compatible password manager |
| **Documenso** | [stacks/documenso/](../stacks/documenso/) | Dedicated PostgreSQL 16 | Tier 2 (CF Tunnel) | Self-hosted electronic document signing |
| **OpenProject** | [stacks/openproject/](../stacks/openproject/) | Dedicated PostgreSQL + `opdata` | Tier 2 / Private | Project management & issue tracking (dedicated R2 backup component) |
| **Memos** | [stacks/memos/](../stacks/memos/) | Local volume | Tier 2 (CF Tunnel) | Lightweight privacy-first notes & microblogging |
| **BentoPDF** | [stacks/bentopdf/](../stacks/bentopdf/) | Stateless | Tier 2 (CF Tunnel) | Client-side PDF manipulation utilities |
| **Calendarr** | [stacks/calendarr/](../stacks/calendarr/) | Local volume | Tier 2 (CF Tunnel) | Media release calendar with iCal/RSS feeds |
| **Syncthing** | [stacks/syncthing/](../stacks/syncthing/) | Host storage | Tier 3 (Tailscale/LAN) | Continuous P2P file synchronization |
| **Mailer Relay** | [stacks/mailer-relay/](../stacks/mailer-relay/) | Stateless | Tier 0 (Internal) | Lightweight Go SMTP relay for internal container notifications |

## Shared Data Layer

Relational, time-series, cache, and search backends live on the internal `homelab` Docker bridge (Tier 0) with no public routing:
- [postgresql](../stacks/postgresql/) (PostgreSQL 16 — backed up nightly to R2)
- [timescale](../stacks/timescale/) (TimescaleDB HA / PG 18)
- [redis](../stacks/redis/) & [meilisearch](../stacks/meilisearch/)
