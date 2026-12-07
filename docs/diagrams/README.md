# Architecture & System Diagrams

Visual diagrams for the homelab infrastructure, authored with two complementary toolchains:

- **Interactive HTML (`interactive/`)** — Built and showcase-validated with **Archify** (pan/zoom, light/dark toggle, search, guided chapter views, relationship tracing, and PNG/SVG export). Typed JSON sources live in [`specs/`](specs/).
- **Editorial HTML & Embeddable SVGs (`editorial/`, `svg/`)** — Built and verified with **`diagram-design`** (4px grid, orthogonal rounded elbows, Instrument Serif / Geist typography, accessible `<svg role="img">`).

---

## Interactive Viewers (Archify Showcase)

> **Live Browser Portal (GitHub Pages)**: https://khw315.github.io/homelab/

| Diagram | Type | Live Interactive Viewer | Local HTML | Source Spec |
|---|---|---|---|---|
| **Homelab Multi-Tier Architecture** | `architecture` | [Open Live →](https://khw315.github.io/homelab/interactive/homelab-architecture.html) | [homelab-architecture.html](interactive/homelab-architecture.html) | [homelab-architecture.json](specs/homelab-architecture.json) |
| **Homelab Ingress Request Sequences** | `sequence` | [Open Live →](https://khw315.github.io/homelab/interactive/traffic-sequences.html) | [traffic-sequences.html](interactive/traffic-sequences.html) | [traffic-sequences.json](specs/traffic-sequences.json) |
| **Observability & Alerting Pipeline** | `dataflow` | [Open Live →](https://khw315.github.io/homelab/interactive/observability-dataflow.html) | [observability-dataflow.html](interactive/observability-dataflow.html) | [observability-dataflow.json](specs/observability-dataflow.json) |
| **Zero-to-Production Home Server Rebuild** | `workflow` | [Open Live →](https://khw315.github.io/homelab/interactive/bootstrap-workflow.html) | [bootstrap-workflow.html](interactive/bootstrap-workflow.html) | [bootstrap-workflow.json](specs/bootstrap-workflow.json) |

---

## Editorial Figures (`diagram-design`)

### 1. Homelab Multi-Tier Topology
![Homelab Multi-Tier Topology](svg/homelab-topology.svg)
- Standalone editorial HTML: [editorial/homelab-topology.html](editorial/homelab-topology.html) · Raw SVG: [svg/homelab-topology.svg](svg/homelab-topology.svg)

### 2. Split Home LAN & Container DNS Flow
![Split Home LAN and Container DNS Flow](svg/dns-split-flow.svg)
- Standalone editorial HTML: [editorial/dns-split-flow.html](editorial/dns-split-flow.html) · Raw SVG: [svg/dns-split-flow.svg](svg/dns-split-flow.svg)

### 3. Defense-in-Depth Security Layers
![Defense-in-Depth Security Layers](svg/security-layers.svg)
- Standalone editorial HTML: [editorial/security-layers.html](editorial/security-layers.html) · Raw SVG: [svg/security-layers.svg](svg/security-layers.svg)

### 4. Self-Hosted Mailserver Architecture
![Self-Hosted Mailserver Architecture](svg/mail-architecture.svg)
- Standalone editorial HTML: [editorial/mail-architecture.html](editorial/mail-architecture.html) · Raw SVG: [svg/mail-architecture.svg](svg/mail-architecture.svg)

### 5. Media Request & VPN Acquisition Pipeline
![Media Request and VPN Acquisition Pipeline](svg/media-pipeline.svg)
- Standalone editorial HTML: [editorial/media-pipeline.html](editorial/media-pipeline.html) · Raw SVG: [svg/media-pipeline.svg](svg/media-pipeline.svg)

### 6. Backup & Disaster Recovery Pipeline
![Backup and Disaster Recovery Pipeline](svg/backup-dr-flow.svg)
- Standalone editorial HTML: [editorial/backup-dr-flow.html](editorial/backup-dr-flow.html) · Raw SVG: [svg/backup-dr-flow.svg](svg/backup-dr-flow.svg)
