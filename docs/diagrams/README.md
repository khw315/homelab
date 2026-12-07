# Architecture & System Diagrams

Visual diagrams for the homelab infrastructure, authored with two complementary toolchains:

- **Interactive HTML (`interactive/`)** — Built and showcase-validated with **Archify** (pan/zoom, light/dark toggle, search, guided chapter views, relationship tracing, and PNG/SVG export). Typed JSON sources live in [`specs/`](specs/).
- **Editorial HTML & Embeddable SVGs (`editorial/`, `svg/`)** — Built and verified with **`diagram-design`** (4px grid, orthogonal rounded elbows, Instrument Serif / Geist typography, accessible `<svg role="img">`).

---

## Interactive Viewers (Archify Showcase)

| Diagram | Type | Interactive HTML | Source Spec |
|---|---|---|---|
| **Homelab Multi-Tier Architecture** | `architecture` | [interactive/homelab-architecture.html](interactive/homelab-architecture.html) | [specs/homelab-architecture.json](specs/homelab-architecture.json) |
| **Homelab Ingress Request Sequences** | `sequence` | [interactive/traffic-sequences.html](interactive/traffic-sequences.html) | [specs/traffic-sequences.json](specs/traffic-sequences.json) |
| **Observability & Alerting Pipeline** | `dataflow` | [interactive/observability-dataflow.html](interactive/observability-dataflow.html) | [specs/observability-dataflow.json](specs/observability-dataflow.json) |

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
