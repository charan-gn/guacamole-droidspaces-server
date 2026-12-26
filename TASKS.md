# Task List — OnePlus 7 Pro (guacamole) LineageOS + DroidSpaces Server

Legend: `[ ]` todo · `[~]` in progress/blocked · `[x]` done.
Tags: `[phone]` needs device connected; `[remote]` can be done without phone; `[ci]` GitHub Actions compile job.

> Planning only for now. Do not start flash tasks until Phase 0 is complete.
> **No screen on the phone:** everything must run through **one headless script**
> over USB/ADB/fastboot/EDL/scrcpy/SSH. Any compilation runs on **GitHub Actions**.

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
- [x] `[remote]` User chose to **keep LineageOS 17.1** and use **GameHub**
      (`com.xiaoji.egggame`) for PC games; ArmadaOS port dropped (2026-12-25).
- [x] `[remote]` User requires **one headless script for everything** (phone has
      no screen) and **GitHub Actions for any compilation** (2026-12-25).
- [ ] `[remote]` Confirm safety guardrails and never-touch list in the single
      script (`frp`, `devinfo`, `sec`, `ssd`, `keystore`, `misc`; `userdata`
      wiped only as part of the confirmed clean rebuild).
- [ ] `[remote]` Confirm headless-only path for every step: USB/ADB/fastboot/EDL
      by default, **scrcpy** virtual display for any GUI step (GameHub setup,
      first-boot wizard); external USB-C display + keyboard/mouse only as
      optional fallback.
- [x] `[remote]` Clean EDL reset chosen (`guacamole_21_O.07_190512_unlocked.zip`,
      OOS 9.5.3) followed by OOS 10.3.x firmware, based on user's clean-slate
      request and LOS 17.1 Android 10 requirement.

### Phase 0 acceptance
- Device state is documented and backed up enough to recover from a bootloop.
- Clean wipe is explicitly authorized; no unknown partition is written.
- No step requires touching the phone's broken screen.

## Phase 1 — Artifact acquisition, single script, CI compile (no phone needed)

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
- [ci] `[remote]` Fallback: add GitHub Actions workflow to build
      `lineage-17.1-*-guacamole-signed.zip` from LineageOS 17.1 source if the
      archived artifact fails checksum/signature checks; document runner
      disk/time needs.
- [~] `[remote]` Acquire matching LineageOS 17.1 recovery image
      (`lineage-17.1-20210214-recovery-guacamole.img`, 100,663,296 bytes) and
      verify SHA256.
- [x] `[remote]` Download kernel release `v1.0` artifacts:
      `AnyKernel3-guacamole.zip`, `ndk-boot.img`, `Image.gz-dtb` to
      `~/guacamole-work/kernel/` (SHA256 computed; see manifest).
- [~] `[ci]` `[remote]` Add **GitHub Actions workflow** in this repo to compile the
      latest custom kernel from `charan-gn/guacamole-droidspaces-kernel` `main`
      with NDK Clang `r416183b` + GCC 4.9 (or reuse the kernel repo's working
      `.github/workflows/build.yml`), package `Image.gz-dtb` into
      `AnyKernel3-guacamole.zip` + build `ndk-boot.img`, and upload artifacts
      with `SHA256SUMS`. No local kernel compilation. Added
      `.github/workflows/build-kernel.yml`; first GitHub run not done yet.
- [ ] `[remote]` Decide: use release v1.0 kernel as-is, or trigger the GitHub
      Actions workflow to rebuild latest `main` (June 10 commits add extra
      DroidSpaces flags) and publish a new `v1.1` release with the CI artifacts.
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
      do not install MindTheGapps/OpenGApps; sideload GameHub APK separately.
- [~] `[remote]` Write **ONE headless orchestrator script** (`guacamole.sh`) at
      repo root as the single entry point for all phases: initial version written
      2026-12-25; `bash -n` + `--dry-run all` pass; device tests and full
      provision automation pending.
      - detects device mode automatically (adb / fastboot / recovery / EDL)
      - subcommands/steps: `stage`, `build-kernel` (triggers GitHub Actions,
        waits, downloads + hashes artifacts), `backup`, `flash-oos9`,
        `flash-oos10`, `flash-lineage`, `kernel-magisk`, `verify`, `provision`,
        `gamehub`, `all`
      - flags: `--dry-run`, `--yes`/explicit confirmations before wipe/format,
        `--from`/`--only` to resume, logs to `~/guacamole-work/logs/`, state
        file, never-touch partition guardrails
      - non-interactive from laptop; no touchscreen/on-device input required
      - secrets (Tailscale auth key, Wi-Fi credentials) from env/args only,
        never written to git
- [~] `[remote]` Script step `stage`: download/verify OOS 9 zip, LOS 17.1
      ROM/recovery, kernel/Magisk/vbmeta, OOS 10 firmware, GameHub APK; generate
      and verify `~/guacamole-work/SHA256SUMS`. Implemented in `guacamole.sh`;
      run on laptop with real artifacts to populate/verify the manifest.
- [~] `[remote]` Script step `backup`: pull current `boot_a/b`, `dtbo_a/b`,
      `vbmeta_a/b`, GPT/partition table and props (slot, unlock, battery) via
      fastboot/EDL; store blobs outside git with hash manifest. Implemented
      (adb root dd / EDL read / fastboot props); device test pending.
- [~] `[remote]` Script step `flash-oos9`: extract OPS automatically
      (`opscrypto.py decrypt`), use verified OOS 9 firehose programmer
      (`~/pmedl-work/oos9-loader/prog_firehose_ddr.elf`), flash both slots via
      EDL, skip `frp`, `devinfo`, `sec`, `ssd`, `keystore`, `misc`; wipe
      userdata only after confirmation. Implemented; device test pending.
- [~] `[remote]` Script step `flash-oos10`: fastboot flash the full OOS 10.3.5
      image set from `~/external/home-backup/root-firmware/` to both slots, wipe
      userdata/metadata for the clean Android 10 base after confirmation.
      Implemented; device test pending.
- [~] `[remote]` Script step `flash-lineage`: flash LOS 17.1 recovery, boot into
      recovery without screen touches, format data, `adb sideload` the ROM,
      wait for `sys.boot_completed=1`. Implemented with `fastboot -w` +
      `adb reboot sideload` attempt and optional `RECOVERY_SIDELOAD_HOOK`;
      device test pending.
- [~] `[remote]` Script step `kernel-magisk`: install kernel via AnyKernel3 in
      recovery or flash boot to both slots, `--disable-verity
      --disable-verification` vbmeta, install Magisk, verify boot + config +
      hardware; rollback path on bootloop. Implemented with local Magisk
      `boot_patch.sh` patching of `ndk-boot.img` + fastboot flash + rollback;
      device test pending.
- [~] `[remote]` Script step `provision`: headless post-boot setup over ADB/SSH
      (wireless ADB, scrcpy helper, DroidSpaces + Debian 13 rootfs, Tailscale,
      SSH keys, base tools, Navidrome/Jellyfin/code-server/AdGuard Home as
      chosen, GameHub APK sideload). Partial: wireless ADB + optional
      `DROIDSPACES_APK` install + `PROVISION_HOOK`; container/services still
      need implementation.
- [~] `[remote]` Script step `verify`: collect `getprop`, `uname -a`, kernel
      config flags, dmesg/logcat, service/health checks; write `STATUS.md` and
      hashes into repo. Implemented; device test pending.
- [~] `[remote]` Test script without phone: `bash -n`, ShellCheck if available,
      full `--dry-run` walkthrough, checksum/manifest verification. `bash -n`
      and `--dry-run all` pass; ShellCheck not installed; real-artifact
      manifest/stage verification pending on laptop.

### Phase 1 acceptance
- `lineage-17.1` ROM, matching recovery, custom kernel, Magisk, OOS 9 reset
  package, and OOS 10 firmware base are present and hashed locally.
- One headless script exists and passes `--dry-run`; all compilation is done by
  GitHub Actions and downloaded artifacts are checksum-verified.
- Choice of release vs rebuilt kernel is recorded with reason.

## Phase 1b — Clean reset (OOS 9.5.3) then OOS 10 firmware base

Order is deliberate: OOS 9.5.3 clears old data/firmware state; OOS 10.3.5 then
provides the Android 10 firmware LOS 17.1 requires. All steps run from the
single script.

- [ ] `[phone]` Script verifies device is `guacamole` (not `guacamoleb`),
      bootloader unlocked, battery adequate, and current EDL/fastboot mode
      visible.
- [ ] `[phone]` **Confirm immediately before wipe** that all existing Android
      data may be destroyed (user requested clean slate on 2026-12-25).
- [ ] `[phone]` Script backs up current partition table/GPT and boot-chain
      hashes if reachable; at minimum records current slot/OS/firmware.
- [ ] `[phone]` Script clean EDL/MSM flashes OOS 9.5.3 global
      (`guacamole_21_O.07_190512_unlocked.zip`) with never-touch guardrails
      (`frp`, `devinfo`, `sec`, `ssd`, `keystore`, `misc`; `userdata` wiped only
      as part of the approved clean reset).
- [ ] `[phone]` Script lets OOS 9 boot/verify if useful, then flashes full OOS
      10.3.5 fastboot images (`~/external/home-backup/root-firmware/`) to both
      slots as needed, wiping userdata again for a clean Android 10 base.
- [ ] `[phone]` Script verifies OOS 10 boots or at least fastboot/recovery is
      reachable; records build `10.3.5.GM21AA` / Android 10 before proceeding.

### Phase 1b acceptance
- Phone is on clean OOS 10.3.x firmware (Android 10) after the OOS 9.5.3 reset.
- Any failure is recoverable via EDL without touching restricted partitions.

## Phase 2 — Flash LineageOS 17.1 and first boot

- [ ] `[phone]` Script reboots into fastboot/recovery; confirms host sees device.
- [ ] `[phone]` Script checks `fastboot getvar unlocked` (must be yes), current
      slot, and battery; confirms checksummed artifacts match device codename.
- [ ] `[phone]` Script ensures stock boot/recovery backups exist before writing.
- [ ] `[phone]` Script flashes LineageOS 17.1 following official install steps
      (recovery/boot, dtbo/vbmeta as needed, format data, sideload ROM). No
      GApps. User already authorized full wipe on 2026-12-25; reconfirm
      immediately before formatting.
- [ ] `[phone]` Script boots to system and verifies headless:
      - `adb devices` shows `device`
      - `getprop sys.boot_completed` == `1`
      - `getprop ro.build.display.id` and `uname -a` recorded
- [ ] `[phone]` Capture baseline logcat/dmesg; confirm stock kernel boots before
      flashing custom kernel.
- [ ] `[phone]` Enable ADB over network if useful; authorize workstation;
      confirm no step needs the broken screen (`scrcpy` covers GUI-only steps).

### Phase 2 acceptance
- LineageOS 17.1 boots to completed boot and accepts ADB commands.
- Device is recoverable (stock boot/recovery known).

## Phase 3 — Custom kernel + Magisk + verification

- [ ] `[phone]` Optional safe test with `fastboot boot` on a compatible boot
      image; do not flash boot partitions during the first test.
- [ ] `[phone]` Script flashes/sideloads `AnyKernel3-guacamole.zip` via Lineage
      recovery (or flashes custom boot image to both slots per `GUIDE.md`);
      confirms AnyKernel3 detects `guacamole`/`guacamoleb` and writes both slots.
- [ ] `[phone]` Script installs Magisk (patch boot or flash zip) and reboots.
- [ ] `[ci]` When rebuilding kernel, compile it on GitHub Actions (workflow in
      this repo / kernel repo), download and hash the artifact, and update the
      AnyKernel3 zip; never compile on the laptop or phone.
- [ ] `[phone]` Script verifies boot after custom kernel:
      - `adb shell getprop sys.boot_completed` == `1`
      - `adb shell uname -a` shows expected custom kernel version
      - no boot animation hang over 2–3 minutes
- [ ] `[phone]` Script verifies kernel config flags from `/proc/config.gz` or
      `extract-ikconfig`:
      - `CONFIG_NAMESPACES=y`
      - `CONFIG_PID_NS=y`, `CONFIG_IPC_NS=y`, `CONFIG_UTS_NS=y`
      - `CONFIG_TUN=y`, `CONFIG_VETH=y`, `CONFIG_BLK_DEV_LOOP=y`
      - `CONFIG_DEVTMPFS=y`, `CONFIG_DEVTMPFS_MOUNT=y`
      - `CONFIG_CGROUP_DEVICE=y`, `CONFIG_CGROUP_PIDS=y`
      - `CONFIG_NF_TABLES=y`, `CONFIG_NETFILTER_XT_TARGET_MASQUERADE=y`
      - `CONFIG_ANDROID_PARANOID_NETWORK` unset
- [ ] `[phone]` Script verifies hardware under custom kernel: Wi-Fi, ADB,
      storage, audio, Bluetooth, USB; captures dmesg errors.
- [ ] `[phone]` Failure branch: if bootloop, script restores stock `boot` to both
      slots, recovers logs, diagnoses vendor modules/DTB/toolchain/config; does
      not wipe data unless required and confirmed.
- [ ] `[remote]` Write `STATUS.md` with working versions, hashes, exact flash
      sequence, and known issues.

### Phase 3 acceptance
- Custom kernel boots LineageOS 17.1 to `sys.boot_completed=1`.
- DroidSpaces namespace/network/loop requirements are verified in config.

## Phase 4 — DroidSpaces runtime and remote access

- [ ] `[phone]` Script installs DroidSpaces app/CLI (from
      `charan-gn/Droidspaces-OSS` or official build); verifies root prompt/access.
- [ ] `[phone]` Script deploys Debian 13 rootfs container with systemd, host
      networking, and persistent storage.
- [ ] `[phone]` Configure container hostname, key-based SSH, `openssh-server`,
      and disable password login.
- [ ] `[phone]` Enable DroidSpaces daemon/autostart so the container starts at
      boot before unlock.
- [ ] `[phone]` Set up remote access with **Tailscale** (chosen): join the phone
      to the user's tailnet (auth key via env/argument), enable `tailscaled`,
      record Tailscale IP and hostname; keep LAN SSH as local fallback.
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
- Navidrome, Jellyfin, rclone mount (if chosen), code-server, and AdGuard Home
  all survive reboot and are reachable over LAN/Tailscale as intended.
- No service is exposed publicly without authentication.

## Phase 5b — GameHub on LineageOS 17.1 (no GApps)

User chose GameHub (`com.xiaoji.egggame`) for PC/Steam games on LineageOS 17.1
instead of porting ArmadaOS. No Play Store/GApps: sideload the APK and drive GUI
setup through `scrcpy`.

- [x] `[remote]` User chose keep LineageOS 17.1 + **GameHub**, dropping the
      ArmadaOS port (2026-12-25).
- [ ] `[remote]` Acquire trusted arm64 GameHub APK (APKMirror/APKPure/official),
      verify signature/hash; confirm a version supports **Android 10** (LOS
      17.1). Record fallback older version if latest requires newer Android.
- [ ] `[remote]` Script step `gamehub`: `adb install -r` GameHub APK and grant
      storage/media permissions; no Google login/Play Services required.
- [ ] `[phone]` Set up `scrcpy` on laptop (USB + wireless ADB) for virtual
      display, keyboard/mouse, and controller input; verify GameHub is fully
      usable without the phone's broken screen.
- [ ] `[phone]` Configure GameHub runtime (Wine/Box64/DXVK/VKD3D/Turnip Adreno
      640 drivers as offered); watch Android 10 compatibility.
- [ ] `[phone]` Load/verify user-owned game(s) in GameHub; launch over scrcpy;
      document storage/container path, graphics/controller settings, and known
      issues (e.g. native-Vulkan/Mali notes may not apply to Adreno).
- [ ] `[phone]` Check thermals/battery/performance while gaming and confirm
      server services + Tailscale stay healthy.

### Phase 5b acceptance
- GameHub installs and launches a game on LineageOS 17.1 without GApps.
- GameHub is controllable from the laptop via `scrcpy`; configuration documented.

## Phase 6 — Reliability, backups, automation

- [ ] `[phone]` Configure battery charge limit, monitor thermals, and document
      safe always-on enclosure/cooling.
- [ ] `[phone]` Automated backups: config/git, service databases, media metadata;
      periodic rclone sync; test a restore.
- [ ] `[phone]` Health checks: systemd auto-restart units, uptime monitor,
      disk/battery temperature checks.
- [ ] `[remote]` Write recovery runbook: bootloop, lost ADB, no display,
      reflashing stock/base, restoring custom kernel.
- [ ] `[remote]` Single script is resumable/idempotent per phase and can recover
      from bootloop/lost ADB using only EDL/fastboot/ADB instructions.
- [ ] `[phone]` Full reboot test and power-loss test; verify all services and SSH
      come back.
- [ ] `[phone]` End-to-end test: run the single script from clean OOS 9 state to
      provisioned server + GameHub; archive logs and final `STATUS.md`.

### Phase 6 acceptance
- Recovery steps documented; backups tested; headless reboot is reliable.
- Script realistically covers the entire build from OOS 9 reset to provisioned
  server + GameHub.

## Phase 7 — Experimental options (only after Phases 0–6 are stable)

- [ ] `[remote]` Evaluate Renegade Project UEFI (`boot-guacamole.img` from
      `edk2-porting/edk2-msm` release `2301.1`) + mainline Linux/postmarketOS;
      document headless boot configuration and rollback path.
- [ ] `[remote]` Track SteamOS ARM / Zaviya: currently no SM8150 (Snapdragon 855)
      support; if ever pursued, scope kernel + Adreno 640/Mesa + OpenABL port.
- [ ] Decide final platform (Android + DroidSpaces vs mainline Linux) from
      measured stability and hardware support.
- [x] ArmadaOS port on `guacamole` dropped by user (keep LineageOS 17.1 +
      GameHub) (2026-12-25).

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
- [x] User decisions recorded: keep LineageOS 17.1 + GameHub (no ArmadaOS), one
      headless script for everything because phone has no screen, GitHub Actions
      for any compilation (2026-12-25).
- [x] Confirmed kernel repo already has GitHub Actions workflow
      `.github/workflows/build.yml`; last successful runs on 2026-06-01.

## Open decision tasks

- [ ] Confirm the required OOS 10.3.x firmware step between clean OOS 9 and
      LineageOS 17.1 (LOS 17.1 does not support OOS 9 firmware).
- [ ] GameHub APK source preference (APKMirror / APKPure / official) and which
      user-owned game to test first; whether Steam login inside GameHub/Wine is
      needed.
- [ ] Decide whether to use Google cloud storage via rclone, or skip it entirely.
- [ ] Provide the Tailscale account/tailnet (or auth key method) the phone should
      join.
- [ ] Optional LAN fallback: decide DHCP reservation/static IP or mDNS.
