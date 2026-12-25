# OnePlus 7 Pro (guacamole) — LineageOS + DroidSpaces Server Plan

Planning repo for rebuilding a headless OnePlus 7 Pro as a LineageOS/DroidSpaces
workstation and home server.

Nothing here is auto-executed. The phone is not currently connected, and no
flashing has been done in this phase.

## Goal

1. Boot LineageOS on the OnePlus 7 Pro with the custom DroidSpaces kernel from
   [`charan-gn/guacamole-droidspaces-kernel`](https://github.com/charan-gn/guacamole-droidspaces-kernel).
2. Turn it into a headless home server + coding workstation:
   - music server (Navidrome)
   - movie server (Jellyfin)
   - Google Drive/Workspace storage via rclone
   - code workstation (SSH/tmux/code-server, optional X11 forwarding)
   - network-wide ad blocker (AdGuard Home / Pi-hole)
3. Keep it headless-friendly: control via ADB/fastboot/SSH; external USB-C
   display + keyboard/mouse is a fallback, not a requirement.

## Chosen path (easiest first)

**Primary: LineageOS 17.1 (Android 10) + custom kernel release + Magisk + DroidSpaces.**

| Option | Status | Why |
|---|---|---|
| **LOS 17.1 + `guacamole-droidspaces-kernel`** | **Primary** | Kernel repo is built for LOS 17.1; prebuilt `AnyKernel3-guacamole.zip` exists; AnyKernel3 supports `guacamole`/`guacamoleb` |
| LOS 18.1 + `guacamole-droidspaces-rom` | Fallback | ROM workflow last failed; earlier 17.1 kernel on 18.1 hung at boot animation (missing Android 11 kernel features) |
| Renegade UEFI + mainline Linux | Experimental | UEFI image exists for guacamole, but needs separate Linux rootfs/headless boot work; do only after Android stack is stable |
| SteamOS ARM / Zaviya | Not supported | Zaviya supports SM8250/SM8550/SM8650/SM8750 handhelds, not SM8150/OnePlus 7 Pro |

## Current status (2026-12-25)

- Device: OnePlus 7 Pro (`guacamole`, GM1911/1917, SM8150), bootloader unlocked.
- Display: broken/none; external USB-C DP display + keyboard/mouse available.
- USB: **not connected** at last check (no adb/fastboot/EDL device visible).
- Nothing flashed in this phase.
- OOS 9.5.3 Mega download hit HTTP 509 quota (only partial `.ops`); official
  OOS 9 RAR remains password-locked. Not needed if LOS 17.1 path works.

## Repos and local artifacts

- Kernel repo: <https://github.com/charan-gn/guacamole-droidspaces-kernel>
  - Release `v1.0`: `AnyKernel3-guacamole.zip`, `ndk-boot.img`, `Image.gz-dtb`
  - `GUIDE.md` documents NDK Clang `r416183b` + GCC 4.9 requirement
  - Later `main` commits add extra DroidSpaces flags (DEVTMPFS, ADDRTYPE,
    CGROUP/PIDS, BRIDGE_NETFILTER, no stack protector)
- ROM build repo: <https://github.com/charan-gn/guacamole-droidspaces-rom>
  - LOS 18.1 custom build + PickleHik3 + DroidSpaces; last ROM workflow failed
  - Kernel workflow succeeded after PSI/PID_NS/defconfig fixes; fallback reference
- DroidSpaces: <https://github.com/charan-gn/Droidspaces-OSS>
- EDL tool: <https://github.com/charan-gn/ultimate-unbrick-tool>
- Renegade UEFI: <https://github.com/edk2-porting/edk2-msm> release `2301.1`
  - `boot-guacamole.img` (7,024,640 bytes) saved locally at
    `~/pmedl-work/renegade/boot-guacamole.img`
  - sha256: `e6ae6b5a83ec3c14b8b2f567f4dd87d680b8e68269a294c52b573b4eb0320d2c`
- OOS 10 fallback fastboot images: `~/external/home-backup/root-firmware/`

## Safety rules

- **Never touch** via EDL: `frp`, `devinfo`, `sec`, `ssd`, `keystore`, `misc`,
  `userdata` (except explicit, confirmed data format when changing ROM base).
- Verify device model/projid, bootloader unlock state, active slot, and battery
  before any flash.
- Prefer fastboot/recovery over EDL when the phone is reachable.
- Keep stock `boot`/`dtbo`/`vbmeta` backups and checksums.
- Do not run destructive commands or format data without explicit confirmation.
- Headless verification: `adb`, `fastboot`, SSH; external display/keyboard fallback.
- Always-on phone: charge limit, cooling, battery health monitoring.
- "Unlimited Google storage" depends on the Workspace/Shared Drive account;
  rclone cannot bypass Google quotas or ToS.

## Task list

Full checklist with acceptance criteria: [`TASKS.md`](TASKS.md).

## Open questions for the user

1. Keep or wipe existing Android data on the phone? (Currently unknown state.)
2. Root preference: Magisk v30.7 (in kernel repo) or KernelSU?
3. GApps wanted on LOS 17.1 (MindTheGapps Android 10) or clean/no GApps?
4. Which Google account/Workspace/Shared Drive is available for rclone?
5. Preferred LAN access: static IP/reservation, mDNS, or Tailscale?
