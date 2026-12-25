# OnePlus 7 Pro (guacamole) — LineageOS + DroidSpaces Server Plan

Planning repo for rebuilding a headless OnePlus 7 Pro as a LineageOS/DroidSpaces
workstation and home server.

No flashing has been done in this phase; the phone is not currently connected.
Artifact staging (downloads + checksums) is safe and does not touch the phone.

## Goal

1. Boot LineageOS on the OnePlus 7 Pro with the custom DroidSpaces kernel from
   [`charan-gn/guacamole-droidspaces-kernel`](https://github.com/charan-gn/guacamole-droidspaces-kernel).
2. Turn it into a headless home server + coding workstation:
   - music server (Navidrome)
   - movie server (Jellyfin)
   - optional Google Drive/Workspace storage via rclone (cloud mount/sync, not
     remote access)
   - code workstation (SSH/tmux/code-server, optional X11 forwarding)
   - network-wide ad blocker (AdGuard Home / Pi-hole)
3. Keep it headless-friendly: control via ADB/fastboot/SSH/Tailscale; external
   USB-C display + keyboard/mouse is a fallback, not a requirement.

## Chosen path (easiest first)

**Primary: clean OOS 9 reset -> OOS 10.3.x firmware -> LineageOS 17.1 (Android 10)
+ custom kernel release + Magisk v30.7 + DroidSpaces; no GApps; Tailscale for
remote access.**

User decisions (2026-12-25):
- Wipe everything currently on the phone for the clean rebuild.
- Root with **Magisk v30.7**.
- **No GApps** (clean LineageOS 17.1).
- Remote access via **Tailscale**.
- **rclone** is cloud storage sync/mount (for Google Drive/Workspace), not a
  remote-access tool. It is optional and only needed if Google cloud storage is
  actually wanted alongside Tailscale.

**Firmware constraint:** official LineageOS 17.1 for `guacamole` requires Android
10 firmware (LineageOS wiki `guacamole.yml` at the 17.1 release said
`needs Android 10 firmware`, and the final 17.1 builds use OOS 10.x blobs). OOS
9.5.3 is Android 9, so flashing LOS 17.1 directly over OOS 9 is unsupported.
The clean path is therefore:

1. Clean EDL/MSM flash of **OOS 9.5.3 global** (`guacamole_21_O.07_190512_unlocked.zip`)
   — full reset/wipe of the current OOS 11 state.
2. Flash **OOS 10.3.5 GM21AA** full fastboot images (local fallback package,
   Android 10 firmware). Optional: upgrade this step to OOS 10.3.8 if needed.
3. Flash official **LineageOS 17.1** (`20210214` build) + matching recovery,
   format data for the clean install if needed.
4. Flash custom kernel + Magisk and verify headless boot.

| Option | Status | Why |
|---|---|---|
| **Clean OOS 9.5.3 -> OOS 10.3.x -> LOS 17.1 + `guacamole-droidspaces-kernel`** | **Primary** | Matches user's clean-slate request and LOS 17.1's Android 10 firmware requirement; kernel release `v1.0` has prebuilt AnyKernel3 |
| LOS 18.1 + `guacamole-droidspaces-rom` | Fallback | ROM workflow last failed; earlier 17.1 kernel on 18.1 hung at boot animation (missing Android 11 kernel features) |
| Renegade UEFI + mainline Linux | Experimental | UEFI image exists for guacamole, but needs separate Linux rootfs/headless boot work; do only after Android stack is stable |
| SteamOS ARM / Zaviya | Not supported | Zaviya supports SM8250/SM8550/SM8650/SM8750 handhelds, not SM8150/OnePlus 7 Pro |

## Current status (2026-12-25)

- Device: OnePlus 7 Pro (`guacamole`, GM1911/1917, SM8150), bootloader unlocked.
- Display: broken/none; external USB-C DP display + keyboard/mouse available.
- USB: **not connected** at last check (no adb/fastboot/EDL device visible).
- Nothing flashed in this phase.
- Clean OOS 9.5.3 global package and official LineageOS 17.1 `20210214`
  ROM/recovery are being staged under `~/guacamole-work/` (with SHA256 manifest).
- OOS 10.3.5 fastboot base is already local at
  `~/external/home-backup/root-firmware/` (Android 10, OOS `10.3.5.GM21AA`, build P.29).
- OOS 9.5.4 EU RAR at `~/pmedl-work/guacamole_21_E.08_190515.rar` is
  password-encrypted and not needed; the global OOS 9.5.3 unlocked ZIP is the
  selected clean-reset package (global `GM21AA`, matches local OOS 10 base).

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
- OOS 10.3.5 full fastboot images: `~/external/home-backup/root-firmware/`
  (`OxygenOS 10.3.5.GM21AA`, Android 10, build P.29)
- Clean OOS 9.5.3 global unlocked ZIP (staging):
  `~/guacamole-work/oos9/guacamole_21_O.07_190512_unlocked.zip`
  (2,704,252,320 bytes; SourceForge `oneplus-7pro-downgrade`)
- Official LineageOS 17.1 `guacamole` (staging):
  - ROM: `~/guacamole-work/lineageos171/lineage-17.1-20210214-nightly-guacamole-signed.zip`
    (776,323,255 bytes; archive.org item `lineageos20210217`)
  - Recovery: `~/guacamole-work/lineageos171/lineage-17.1-20210214-recovery-guacamole.img`
    (100,663,296 bytes; same item)
  - Archive hashes: ROM md5 `edb91d4b7ce1b1835e4f486cf1a9da41`,
    sha1 `3168c7d8063f7323fb276280c071b56cd1778caf`; recovery md5
    `b4c3474525e559f8c4dbba501d167d82`,
    sha1 `4560f29ef431076c727cf433a14963e14a47eb3a`
- Custom kernel `v1.0` / Magisk staging: `~/guacamole-work/kernel/`,
  `~/guacamole-work/magisk/`

## Safety rules

- **Device will be fully wiped** (user explicitly authorized on 2026-12-25:
  "wipe everything that is currently on it"). Still confirm immediately before
  the wipe/format step and keep boot-chain backups where possible.
- **Never touch** via EDL: `frp`, `devinfo`, `sec`, `ssd`, `keystore`, `misc`;
  `userdata` is wiped only as part of the confirmed clean rebuild.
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

## Remote access vs cloud storage

- **Tailscale** (chosen remote access): WireGuard-based private mesh VPN.
  Lets the laptop reach the phone's SSH/web services from anywhere without
  port-forwarding or exposing services to the public internet.
- **rclone** (optional cloud storage tool): syncs/mounts remote storage such as
  Google Drive, OneDrive, S3, etc. It has nothing to do with remote login. Keep
  it only if we actually want Google Drive/Workspace files on the phone.
- **No GApps**: clean LineageOS 17.1 without Google Play services.

## Decisions (2026-12-25)

- Wipe all current phone contents for the clean rebuild.
- Clean OOS 9.5.3 reset flash first, then OOS 10.3.x firmware (Android 10), then
  official LineageOS 17.1 `20210214` build.
- Root with Magisk v30.7.
- No GApps.
- Remote access with Tailscale.
- rclone optional (only for Google Drive/Workspace storage if desired).

## Remaining open questions

1. Acknowledge the required OOS 10.3.x firmware step between clean OOS 9 and
   LineageOS 17.1 (or accept the risk of trying LOS 17.1 on OOS 9 firmware,
   which is unsupported).
2. Do you still want cloud storage via rclone (Google Drive/Workspace), or skip
   Google storage entirely?
3. If using Tailscale: which Tailscale account/tailnet should the phone join?
