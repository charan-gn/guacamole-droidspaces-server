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

## Remote access vs cloud storage

- **Tailscale** (chosen remote access): WireGuard-based private mesh VPN.
  Lets the laptop reach the phone's SSH/web services from anywhere without
  port-forwarding or exposing services to the public internet.
- **rclone** (optional cloud storage tool): syncs/mounts remote storage such as
  Google Drive, OneDrive, S3, etc. It has nothing to do with remote login. Keep
  it only if we actually want Google Drive/Workspace files on the phone.
- **No GApps**: clean LineageOS 17.1 without Google Play services.

## Full task list

_Complete checklist mirrored from [`TASKS.md`](TASKS.md)._

Legend: `[ ]` todo · `[~]` in progress/blocked · `[x]` done.
Tags: `[phone]` needs device connected; `[remote]` can be done without phone.

> Planning only for now. Do not start flash tasks until Phase 0 is complete.

## Phase 0 — Triage and safety gate

- [ ] `[phone]` Connect phone and detect mode:
  - `lsusb` (Android MTP `18d1:4ee1`, fastboot, EDL `05c6:9008`)
  - `adb devices -l`
  - `fastboot devices`
  - `edl printgpt --memory=ufs` only if in EDL
- [ ] `[phone]` Confirm device identity: `guacamole` (7 Pro), not `guacamoleb`/7T;
      record projid, slot, bootloader unlock status, battery level.
- [ ] `[phone]` Determine current OS/firmware state (Android version, OOS base,
      active slot, kernel); take note of whether it boots, recovery works, or it
      is in a bootloop.
- [ ] `[phone]` Back up current `boot_a`, `boot_b`, `dtbo_a`, `dtbo_b`,
      `vbmeta_a`, `vbmeta_b`, and partition table/meta if accessible; store
      hashes in this repo, blobs outside git.
- [x] `[remote]` User chose full wipe of current phone contents, Magisk v30.7,
      no GApps, Tailscale remote access, optional rclone only for Google
      storage (2026-12-25).
- [ ] `[remote]` Confirm safety guardrails and never-touch list in any flash
      script (`frp`, `devinfo`, `sec`, `ssd`, `keystore`, `misc`; `userdata`
      wiped only as part of the confirmed clean rebuild).
- [ ] `[remote]` Confirm external USB-C display + keyboard/mouse or OTG hub is
      available as headless fallback.
- [x] `[remote]` Clean EDL reset chosen (`guacamole_21_O.07_190512_unlocked.zip`,
      OOS 9.5.3) followed by OOS 10.3.x firmware, based on user's clean-slate
      request and LOS 17.1 Android 10 requirement.

### Phase 0 acceptance
- Device state is documented and backed up enough to recover from a bootloop.
- Clean wipe is explicitly authorized; no unknown partition is written.

## Phase 1 — Artifact acquisition (no phone needed)

- [x] `[remote]` Choose LineageOS 17.1 (Android 10) as the primary target:
      matches `guacamole-droidspaces-kernel` (LOS 17.1 kernel tree).
- [x] `[remote]` Confirm LOS 17.1 firmware requirement: Android 10 firmware
      (`guacamole.yml` at 17.1 release required Android 10; final 17.1 builds use
      OOS 10.x blobs). OOS 9.5.3 alone is not a supported LOS 17.1 base.
- [x] `[remote]` User approved clean reset request (wipe old Android state via
      clean OOS 9.5.3 flash) then LineageOS on top (2026-12-25).
- [~] `[remote]` Acquire official LineageOS 17.1 `guacamole` signed ROM zip
      (archive.org item `lineageos20210217`, build `20210214`,
      776,323,255 bytes) and verify SHA256 + signed ZIP cert.
- [ ] `[remote]` Fallback: build `lineage-17.1-*-guacamole-signed.zip` from
      LineageOS 17.1 source in CI/container if archived artifact fails checks.
- [~] `[remote]` Acquire matching LineageOS 17.1 recovery image
      (`lineage-17.1-20210214-recovery-guacamole.img`, 100,663,296 bytes) and
      verify SHA256.
- [x] `[remote]` Download kernel release `v1.0` artifacts:
      `AnyKernel3-guacamole.zip`, `ndk-boot.img`, `Image.gz-dtb` to
      `~/guacamole-work/kernel/` (SHA256 computed; see manifest).
- [ ] `[remote]` Decide: use release v1.0 kernel, or rebuild latest `main`
      (June 10 commits add extra DroidSpaces flags) using NDK Clang `r416183b`
      + GCC 4.9 and publish a new release.
- [x] `[remote]` Root choice: **Magisk v30.7** (user decision); download/verify
      from kernel repo is staged
      (SHA256 `e0d32d2123532860f97123d927b1bb86c4e08e6fd8a48bfc6b5bee0afae9ebd5`).
- [x] `[remote]` Confirm firmware base availability for LOS 17.1:
      local `~/external/home-backup/root-firmware/` is full OOS
      `10.3.5.GM21AA` (Android 10, build P.29) fastboot images.
- [~] `[remote]` Acquire clean OOS 9.5.3 global unlocked reset package
      `guacamole_21_O.07_190512_unlocked.zip` (2,704,252,320 bytes) from
      SourceForge `oneplus-7pro-downgrade` into `~/guacamole-work/oos9/`. This is
      the clean wipe/reset step; NOT the LOS 17.1 firmware base.
- [x] `[remote]` **No GApps** (user decision, 2026-12-25) — clean LineageOS 17.1,
      do not install MindTheGapps/OpenGApps.
- [ ] `[remote]` Stage all artifacts in `~/guacamole-work/` with a `SHA256SUMS`
      manifest and record paths in this repo.
- [ ] `[remote]` Prepare slot-aware flash/sideload scripts with `--dry-run`,
      checksum verification, and explicit confirmations.

### Phase 1 acceptance
- `lineage-17.1` ROM, matching recovery, custom kernel, Magisk, OOS 9 reset
  package, and OOS 10 firmware base are present and hashed locally.
- Choice of release vs rebuilt kernel is recorded with reason.

## Phase 1b — Clean reset (OOS 9.5.3) then OOS 10 firmware base

Order is deliberate: OOS 9.5.3 clears old data/firmware state; OOS 10.3.5 then
provides the Android 10 firmware LOS 17.1 requires.

- [ ] `[phone]` Verify device is `guacamole` (not `guacamoleb`), bootloader
      unlocked, battery adequate, and current EDL/fastboot mode visible.
- [ ] `[phone]` **Confirm immediately before wipe** that all existing Android
      data may be destroyed (user requested clean slate on 2026-12-25).
- [ ] `[phone]` Back up current partition table/GPT and boot-chain hashes if
      reachable; at minimum record current slot/OS/firmware.
- [ ] `[phone]` Clean EDL/MSM flash OOS 9.5.3 global (`guacamole_21_O.07_190512_unlocked.zip`)
      with never-touch guardrails (`frp`, `devinfo`, `sec`, `ssd`, `keystore`,
      `misc`; `userdata` wiped only as part of the approved clean reset).
- [ ] `[phone]` Let OOS 9 boot/verify if useful, then flash full OOS 10.3.5
      fastboot images (`~/external/home-backup/root-firmware/`) to both slots
      as needed, wiping userdata again for a clean Android 10 base.
- [ ] `[phone]` Verify OOS 10 boots or at least fastboot/recovery is reachable;
      record build `10.3.5.GM21AA` / Android 10 before proceeding.

### Phase 1b acceptance
- Phone is on clean OOS 10.3.x firmware (Android 10) after the OOS 9.5.3 reset.
- Any failure is recoverable via EDL without touching restricted partitions.

## Phase 2 — Flash LineageOS 17.1 and first boot

- [ ] `[phone]` Reboot into fastboot or recovery; confirm host sees device.
- [ ] `[phone]` Check `fastboot getvar unlocked` (must be yes), current slot,
      and battery; confirm checksummed artifacts match device codename.
- [ ] `[phone]` Ensure stock boot/recovery backups exist before writing.
- [ ] `[phone]` Flash LineageOS 17.1 following official install steps
      (dtbo/recovery/vbmeta as needed, format data, sideload ROM). No GApps.
      User already authorized the full wipe on 2026-12-25; reconfirm immediately
      before formatting.
- [ ] `[phone]` Boot to system; verify headless:
      - `adb devices` shows `device`
      - `getprop sys.boot_completed` == `1`
      - `getprop ro.build.display.id` and `uname -a` recorded
- [ ] `[phone]` Capture baseline logcat/dmesg; confirm stock kernel boots before
      flashing custom kernel.
- [ ] `[phone]` Enable ADB over network if useful; authorize workstation;
      document any external-display steps needed.

### Phase 2 acceptance
- LineageOS 17.1 boots to completed boot and accepts ADB commands.
- Device is recoverable (stock boot/recovery known).

## Phase 3 — Custom kernel + Magisk + verification

- [ ] `[phone]` Optional safe test with `fastboot boot` on a compatible
      boot image; do not flash boot partitions during the first test.
- [ ] `[phone]` Flash/sideload `AnyKernel3-guacamole.zip` via Lineage recovery
      (or flash custom boot image to both slots per `GUIDE.md`); confirm
      AnyKernel3 detects `guacamole`/`guacamoleb` and writes both slots.
- [ ] `[phone]` Install Magisk (patch boot or flash zip) and reboot.
- [ ] `[phone]` Verify boot after custom kernel:
      - `adb shell getprop sys.boot_completed` == `1`
      - `adb shell uname -a` shows expected custom kernel version
      - no boot animation hang over 2–3 minutes
- [ ] `[phone]` Verify kernel config flags from `/proc/config.gz` or
      `extract-ikconfig`:
      - `CONFIG_NAMESPACES=y`
      - `CONFIG_PID_NS=y`, `CONFIG_IPC_NS=y`, `CONFIG_UTS_NS=y`
      - `CONFIG_TUN=y`, `CONFIG_VETH=y`, `CONFIG_BLK_DEV_LOOP=y`
      - `CONFIG_DEVTMPFS=y`, `CONFIG_DEVTMPFS_MOUNT=y`
      - `CONFIG_CGROUP_DEVICE=y`, `CONFIG_CGROUP_PIDS=y`
      - `CONFIG_NF_TABLES=y`, `CONFIG_NETFILTER_XT_TARGET_MASQUERADE=y`
      - `CONFIG_ANDROID_PARANOID_NETWORK` unset
- [ ] `[phone]` Verify hardware under custom kernel: Wi-Fi, ADB, storage, audio,
      Bluetooth, USB; capture dmesg errors.
- [ ] `[phone]` Failure branch: if bootloop, restore stock `boot` to both slots,
      recover logs, diagnose vendor modules/DTB/toolchain/config; do not wipe
      data unless required and confirmed.
- [ ] `[remote]` Write `STATUS.md` with working versions, hashes, exact flash
      sequence, and known issues.

### Phase 3 acceptance
- Custom kernel boots LineageOS 17.1 to `sys.boot_completed=1`.
- DroidSpaces namespace/network/loop requirements are verified in config.

## Phase 4 — DroidSpaces runtime and remote access

- [ ] `[phone]` Install DroidSpaces app/CLI (from `charan-gn/Droidspaces-OSS`
      or official build); verify root prompt/access works.
- [ ] `[phone]` Deploy Debian 13 rootfs container with systemd, host networking,
      and persistent storage.
- [ ] `[phone]` Configure container hostname, key-based SSH, `openssh-server`,
      and disable password login.
- [ ] `[phone]` Enable DroidSpaces daemon/autostart so the container starts at
      boot before unlock.
- [ ] `[phone]` Set up remote access with **Tailscale** (chosen): join the
      phone to the user's tailnet, enable `tailscaled`, record Tailscale IP and
      hostname; keep LAN SSH as local fallback.
- [ ] `[phone]` Set up X11 forwarding: `ssh -X` over Tailscale/LAN or ADB reverse
      + `socat` bridge to laptop XWayland; test a GUI app; update
      `~/scripts/droidconnect.sh`.
- [ ] `[phone]` Reboot phone headless and verify container + SSH return
      automatically.
- [ ] `[phone]` Install base maintenance tools: tmux, htop, unattended-upgrades,
      logrotate, smartmontools, curl, git.

### Phase 4 acceptance
- `ssh` into Debian container works after a full phone reboot with no display.
- GUI app can render on laptop via X11 forwarding (optional check).

## Phase 5 — Server and workstation services

- [ ] `[phone]` Decide storage layout for media and container data; check free
      space and filesystem options; document backup boundaries.
- [ ] `[phone]` Music server: install/configure Navidrome (systemd service),
      index library, verify playback from laptop browser/Subsonic client.
- [ ] `[phone]` Movie server: install/configure Jellyfin (systemd service);
      test direct play; document CPU/GPU transcoding limits.
- [ ] `[phone]` Optional Google storage: only if wanted, install/configure
      rclone (cloud mount/sync — not remote access); verify upload/download and
      document Workspace/Shared Drive quota and ToS limits. Skip if no Google
      storage is needed; Tailscale already covers remote access.
- [ ] `[phone]` Code workstation: install/configure code-server, Git, SSH keys,
      tmux, build toolchains; verify browser access and a test build.
- [ ] `[phone]` Ad blocker: install AdGuard Home or Pi-hole in container;
      configure DNS (port 53), point router/DHCP to phone; test block + allowlist.
- [ ] `[phone]` Networking: reserve LAN IP, tune Wi-Fi power save/keepalive,
      test USB-C Ethernet hub if available; verify IP survives reboot.
- [ ] `[phone]` Security: nftables/ufw host firewall, no admin ports exposed to
      WAN, strong credentials/keys, admin access via Tailscale (chosen) rather
      than public port-forwards.

### Phase 5 acceptance
- Navidrome, Jellyfin, rclone mount, code-server, and AdGuard Home all survive
  reboot and are reachable over LAN/Tailscale as intended.
- No service is exposed publicly without authentication.

## Phase 6 — Reliability, backups, automation

- [ ] `[phone]` Configure battery charge limit, monitor thermals, and document
      safe always-on enclosure/cooling.
- [ ] `[phone]` Automated backups: config/git, service databases, media metadata;
      periodic rclone sync; test a restore.
- [ ] `[phone]` Health checks: systemd auto-restart units, uptime monitor,
      disk/battery temperature checks.
- [ ] `[remote]` Write recovery runbook: bootloop, lost ADB, no display,
      reflashing stock/base, restoring custom kernel.
- [ ] `[phone]` Full reboot test and power-loss test; verify all services and SSH
      come back.

### Phase 6 acceptance
- Recovery steps documented; backups tested; headless reboot is reliable.

## Phase 7 — Experimental options (only after Phases 0–6 are stable)

- [ ] `[remote]` Evaluate Renegade Project UEFI (`boot-guacamole.img` from
      `edk2-porting/edk2-msm` release `2301.1`) + mainline Linux/postmarketOS;
      document headless boot configuration and rollback path.
- [ ] `[remote]` Track SteamOS ARM / Zaviya: currently no SM8150 (Snapdragon 855)
      support; if ever pursued, scope kernel + Adreno 640/Mesa + OpenABL port.
- [ ] Decide final platform (Android + DroidSpaces vs mainline Linux) from
      measured stability and hardware support.

## Done / decisions already made

- [x] Located custom kernel repo and confirmed LOS 17.1 is the matched kernel tree.
- [x] Confirmed release `v1.0` assets: AnyKernel3 zip, `ndk-boot.img`,
      `Image.gz-dtb`.
- [x] Noted LOS 18.1 ROM workflow failed and earlier LOS 17.1 kernel on 18.1 hung
      at boot animation; keep 18.1 as fallback only.
- [x] Confirmed Renegade Project has guacamole/guacamoleb UEFI targets;
      downloaded `boot-guacamole.img` (hash recorded in README).
- [x] Confirmed Zaviya/SteamOS ARM does not support SM8150.
- [x] Confirmed phone not connected; no flashing performed in this phase.
- [x] User chose clean OOS 9 flash first + LineageOS on top to clear old state
      (2026-12-25); firmware requirement recorded (OOS 9 reset -> OOS 10.3.x
      Android 10 firmware -> LOS 17.1).
- [x] Located official LOS 17.1 `guacamole` archive build `20210214` + matching
      recovery on archive.org item `lineageos20210217`.
- [x] Staged custom kernel release `v1.0` assets and Magisk `v30.7` in
      `~/guacamole-work/`.
- [x] User decisions recorded: full wipe, Magisk v30.7, no GApps, Tailscale
      remote access, rclone optional for Google storage only (2026-12-25).

## Open decision tasks

- [ ] Confirm the required OOS 10.3.x firmware step between clean OOS 9 and
      LineageOS 17.1 (LOS 17.1 does not support OOS 9 firmware).
- [ ] Decide whether to use Google cloud storage via rclone, or skip it entirely.
- [ ] Provide the Tailscale account/tailnet the phone should join.
- [ ] Optional LAN fallback: decide DHCP reservation/static IP or mDNS.
