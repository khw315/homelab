# Engineering Roadmap

Honest backlog of known gaps and planned upgrades for the homelab infrastructure.

---

## Near-Term

- **Image Digest Pinning & Renovate Automation**: Transition active `stacks/*/compose.yaml` manifests from floating `:latest` tags to pinned version + SHA-256 digests using the reference [`platform/github/renovate.json`](../platform/github/renovate.json) policy (blocking major DB upgrades automatically).
- **Scheduled Automated DR Restore Drills**: Add a quarterly verification run restoring the latest Cloudflare R2 PostgreSQL archive into an ephemeral container and running row-count sanity checks.
- **Explicit Memory Caps on Remaining Stacks**: Extend `mem_limit` / `mem_reservation` / `pids_limit` coverage from 22/46 active Home Server stacks to 100% of non-hardware-accelerated services.

---

## Long-Term

- **Copy-on-Write Storage & Local Backup NAS**: Evaluate migrating the 4x SATA `ext4` data drives to ZFS or Btrfs (or adding a dedicated local backup NAS) to gain instant host-level snapshots alongside off-site Cloudflare R2 backups.
- **VLAN Segmentation for IoT & CCTV**: Introduce a managed switch + RouterOS VLANs separating trusted LAN (`VLAN 10`), IoT/Smart Home (`VLAN 20`), and CCTV (`VLAN 30`) at Layer 2 rather than relying solely on MikroTik address lists.
- **Secrets Management Decoupling**: Evaluate moving host `.env` secrets into an encrypted secret store (e.g., SOPS/age or OpenBao) for zero-plaintext-at-rest deployment hooks.
