# Task List — OnePlus 7 Pro (guacamole) LineageOS + DroidSpaces Server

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
- [ ] `[remote]` Confirm safety guardrails and never-touch list in any flash
      script (`frp`, `devinfo`, `sec`, `ssd`, `keystore`, `misc`, `userdata`).
- [ ] `[remote]` Confirm external USB-C display + keyboard/mouse or OTG hub is
      available as headless fallback.
- [ ] Decide whether EDL base restore is required based on observed state;
      prefer fastboot/recovery whenever reachable.

### Phase 0 acceptance
- Device state is documented and backed up enough to recover from a bootloop.
- No unknown partition has been written.

## Phase 1 — Artifact acquisition (no phone needed)

- [x] `[remote]` Choose LineageOS 17.1 (Android 10) as the primary target:
      matches `guacamole-droidspaces-kernel` (LOS 17.1 kernel tree).
- [ ] `[remote]` Acquire an official LineageOS 17.1 `guacamole` signed ROM zip
      from a verified archive/mirror; verify ZIP signature and SHA256.
- [ ] `[remote]` Fallback: build `lineage-17.1-*-guacamole-signed.zip` from
      LineageOS 17.1 source in CI/container if no trustworthy archive exists.
- [ ] `[remote]` Acquire matching LineageOS 17.1 recovery image and/or TWRP for
      `guacamole`; verify checksum.
- [ ] `[remote]` Download kernel release `v1.0` artifacts:
      `AnyKernel3-guacamole.zip`, `ndk-boot.img`, `Image.gz-dtb`; verify SHA256.
- [ ] `[remote]` Decide: use release v1.0 kernel, or rebuild latest `main`
      (June 10 commits add extra DroidSpaces flags) using NDK Clang `r416183b`
      + GCC 4.9 and publish a new release.
- [ ] `[remote]` Download/verify Magisk `v30.7` from kernel repo (or chosen root
      method) for DroidSpaces namespace/root access.
- [ ] `[remote]` Confirm required firmware base for LOS 17.1 (OOS 10.x) and
      whether current phone firmware matches; note local OOS 10 fallback images
      at `~/external/home-backup/root-firmware/`.
- [ ] `[remote]` Choose optional GApps package (MindTheGapps Android 10) or
      explicitly stay GApps-free for the boot test.
- [ ] `[remote]` Stage all artifacts in `~/guacamole-work/` with a `SHA256SUMS`
      manifest and record paths in this repo.
- [ ] `[remote]` Prepare slot-aware flash/sideload scripts with `--dry-run`,
      checksum verification, and explicit confirmations.

### Phase 1 acceptance
- `lineage-17.1` ROM, matching recovery, custom kernel, Magisk, and manifests
  are present and hashed locally.
- Choice of release vs rebuilt kernel is recorded with reason.

## Phase 2 — Flash LineageOS 17.1 and first boot

- [ ] `[phone]` Reboot into fastboot or recovery; confirm host sees device.
- [ ] `[phone]` Check `fastboot getvar unlocked` (must be yes), current slot,
      and battery; confirm checksummed artifacts match device codename.
- [ ] `[phone]` Ensure stock boot/recovery backups exist before writing.
- [ ] `[phone]` Flash LineageOS 17.1 following official install steps
      (dtbo/recovery/vbmeta as needed, sideload ROM). Ask before any data wipe
      or format.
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
- [ ] `[phone]` Set up stable network access: DHCP reservation/static IP, mDNS
      (`avahi-daemon`), or Tailscale; record hostname/IP.
- [ ] `[phone]` Set up X11 forwarding: SSH `-X` or ADB reverse + `socat` bridge to
      laptop XWayland; test a GUI app; update `~/scripts/droidconnect.sh`.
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
- [ ] `[phone]` Google storage: install/configure rclone (crypt remote
      recommended), mount via systemd, verify upload/download; document
      Workspace/Shared Drive quota and ToS limits.
- [ ] `[phone]` Code workstation: install/configure code-server, Git, SSH keys,
      tmux, build toolchains; verify browser access and a test build.
- [ ] `[phone]` Ad blocker: install AdGuard Home or Pi-hole in container;
      configure DNS (port 53), point router/DHCP to phone; test block + allowlist.
- [ ] `[phone]` Networking: reserve LAN IP, tune Wi-Fi power save/keepalive,
      test USB-C Ethernet hub if available; verify IP survives reboot.
- [ ] `[phone]` Security: nftables/ufw host firewall, no admin ports exposed to
      WAN, strong credentials/keys, TLS or Tailscale-only admin access.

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

## Open questions

- Keep or wipe existing Android data on the phone?
- Magisk v30.7 or KernelSU? GApps or clean LOS 17.1?
- Google account type for "unlimited" storage (Workspace/Shared Drive)?
- Fixed LAN IP, mDNS, or Tailscale for remote access?
