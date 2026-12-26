# OnePlus 7 Pro (guacamole) — LineageOS + DroidSpaces Server Plan

Planning repo for rebuilding a headless OnePlus 7 Pro as a LineageOS/DroidSpaces
workstation and home server.

No flashing has been done in this phase; the phone is not currently connected.
Artifact staging (downloads + checksums) is safe and does not touch the phone.

**Constraints:** the phone has **no usable screen**, so every step must be driven
by **one headless script** over USB/ADB/fastboot/EDL (and `scrcpy` for GUI-only
steps). Any compilation (custom kernel, fallback ROM build) runs on **GitHub
Actions**, never locally.

## Goal

1. Boot **LineageOS 18.1** on the OnePlus 7 Pro with the **exact prebuilt
   DroidSpaces kernel** from
   [`charan-gn/guacamole-droidspaces-rom`](https://github.com/charan-gn/guacamole-droidspaces-rom)
   release `anykernel-custom-kernel` (`AnyKernel3-guacamole.zip`, which contains
   `Image.gz-dtb`). Do not rebuild or mirror its kernel workflow.
2. Turn it into a headless home server + coding workstation:
   - music server (Navidrome)
   - movie server (Jellyfin)
   - optional Google Drive/Workspace storage via rclone (cloud mount/sync, not
     remote access)
   - code workstation (SSH/tmux/code-server, optional X11 forwarding)
   - network-wide ad blocker (AdGuard Home / Pi-hole)
3. Keep it headless-friendly: control via ADB/fastboot/SSH/Tailscale; external
   USB-C display + keyboard/mouse is a fallback, not a requirement.

## New plan (2026-12-26) — LineageOS 18.1 online kernel build first

This is the active plan and supersedes the earlier LineageOS 17.1 path.

- **Kernel source (exact prebuilt artifact, kernel only):**
  <https://github.com/charan-gn/guacamole-droidspaces-rom/releases/tag/anykernel-custom-kernel>
  - Use the repo's existing **`AnyKernel3-guacamole.zip`** release asset
    exactly as published — do **not** rebuild the kernel or mirror/run a
    workflow.
  - `AnyKernel3-guacamole.zip` SHA-256:
    `d35c5b02c8f28450d7fdbcdf1e05854dd37fcaa75bbd72d9c7cd8bb05b7eccb7`
  - Embedded `Image.gz-dtb` SHA-256:
    `fcebf89802f47ddce98ee9c5aa8321845b912e10bef929d7fe5b9414c16ecdb1`
  - Forget PickleHik3 entirely; do not use the launcher or full-ROM build.
  - Target ROM base: **LineageOS 18.1 (Android 11)** for `guacamole` with
    that exact kernel.
- **Clean reset / headless flashing tool:**
  <https://github.com/charan-gn/ultimate-unbrick-tool>
  - Start by using `ultimate-unbrick-tool` to flash **OOS 9** onto the
    OnePlus 7 Pro (`guacamole`) **without a display**, with the bootloader
    **unlocked** (and keep it unlocked).
  - Then flash the necessary base/firmware files to install **LineageOS
    18.1** on top, along with a **custom recovery** and the custom kernel.
  - Respect the never-touch list (`frp`, `devinfo`, `sec`, `ssd`, `keystore`,
    `misc`); never re-lock the bootloader.
- **Do the online part first:** download and verify the exact
  `AnyKernel3-guacamole.zip` release asset (and its embedded `Image.gz-dtb`)
  from `guacamole-droidspaces-rom`. No kernel rebuild is needed. Do not flash
  or wipe the phone yet.
- Custom recovery note: LineageOS 18.1 `guacamole` uses recovery-as-boot
  (`BOARD_USES_RECOVERY_AS_BOOT := true`).

## Chosen path (prior LOS 17.1 plan — superseded 2026-12-26)

**Previous primary: clean OOS 9 reset -> OOS 10.3.x firmware -> LineageOS 17.1
(Android 10) + custom kernel release + Magisk v30.7 + DroidSpaces + GameHub;
no GApps; Tailscale for remote access; one headless script; GitHub Actions for
compiling.**

New active direction (2026-12-26): clean OOS 9 reset via
`ultimate-unbrick-tool` -> required firmware/base files + custom recovery ->
**LineageOS 18.1** with the exact prebuilt kernel from
`guacamole-droidspaces-rom` release `anykernel-custom-kernel`
(kernel only; no PickleHik3/ROM build from that repo), starting with
downloading and verifying that artifact before any phone flashing.

User decisions (2026-12-25):
- Wipe everything currently on the phone for the clean rebuild.
- Root with **Magisk v30.7**.
- **No GApps** (clean LineageOS 17.1).
- Remote access via **Tailscale**.
- **rclone** is cloud storage sync/mount (for Google Drive/Workspace), not a
  remote-access tool. It is optional and only needed if Google cloud storage is
  actually wanted alongside Tailscale.
- **Keep LineageOS 17.1 and use GameHub** (`com.xiaoji.egggame`) for PC games;
  do not port ArmadaOS.
- **One headless script** for everything (phone has no screen).
- **GitHub Actions for any compilation** (kernel rebuild / fallback ROM build).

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
| **Clean OOS 9 reset (`ultimate-unbrick-tool`) -> firmware/base + custom recovery -> LOS 18.1 + exact prebuilt DroidSpaces kernel (`guacamole-droidspaces-rom` release `anykernel-custom-kernel`)** | **Primary (new plan 2026-12-26)** | User chose LineageOS 18.1 and the exact published kernel from `guacamole-droidspaces-rom`; PickleHik3, rebuild workflows, and the old LOS 17.1 path are dropped |
| LOS 18.1 + PickleHik3 + full-ROM build from `guacamole-droidspaces-rom` | **Dropped** | User said to forget PickleHik3 and use that repo only for the kernel |
| Clean OOS 9.5.3 -> OOS 10.3.x -> LOS 17.1 + `guacamole-droidspaces-kernel` | **Superseded** | Previous plan before the 2026-12-26 switch to LineageOS 18.1 |
| ArmadaOS port | **Dropped** | User decided to keep LineageOS 17.1 and use GameHub instead (2026-12-25) |
| Renegade UEFI + mainline Linux | Experimental | UEFI image exists for guacamole, but needs separate Linux rootfs/headless boot work; do only after Android stack is stable |
| SteamOS ARM / Zaviya | Not supported | Zaviya supports SM8250/SM8550/SM8650/SM8750 handhelds, not SM8150/OnePlus 7 Pro |

## Current status (2026-12-26)

- Device: OnePlus 7 Pro (`guacamole`, GM1911/1917, SM8150), bootloader unlocked.
- Display: broken/no usable screen. Primary control is headless via USB
  (ADB/fastboot/EDL) + `scrcpy` on the laptop; external USB-C DP display +
  keyboard/mouse is optional fallback only.
- USB: **not connected** at last check (no adb/fastboot/EDL device visible).
- Nothing flashed in this phase (phone not connected).
- **New plan active:** LineageOS 18.1 + exact prebuilt DroidSpaces kernel from
  `guacamole-droidspaces-rom` release `anykernel-custom-kernel`; reset tool is
  `ultimate-unbrick-tool` (OOS 9 first, headless, bootloader stays unlocked).
- **Online artifact:** downloaded the exact
  `AnyKernel3-guacamole.zip` release asset and verified its SHA-256
  (`d35c5b02...eccb7`) and embedded `Image.gz-dtb` SHA-256
  (`fcebf898...ecdb1`). Nothing is rebuilt; no phone flashing yet.
- Prior initial headless script `guacamole.sh` remains from the superseded
  LOS 17.1 plan: steps `stage`, `backup`, `flash-oos9`, `flash-oos10`,
  `flash-lineage`, `kernel-magisk`, `verify`, `provision`, `gamehub`, `all`,
  plus `detect`. `provision` is still partial; device-side steps still need
  real-phone testing and the script has not been retargeted to LOS 18.1 yet.
- Clean OOS 9.5.3 global package and official LineageOS 17.1 `20210214`
  ROM/recovery were being staged under `~/guacamole-work/` for the superseded
  plan (SHA256 manifest once downloads complete).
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
- Kernel/ROM repo: <https://github.com/charan-gn/guacamole-droidspaces-rom>
  - **Active use: exact prebuilt kernel only** — release
    `anykernel-custom-kernel` asset `AnyKernel3-guacamole.zip`
    (`sha256:d35c5b02c8f28450d7fdbcdf1e05854dd37fcaa75bbd72d9c7cd8bb05b7eccb7`).
  - Contains `Image.gz-dtb`
    (`sha256:fcebf89802f47ddce98ee9c5aa8321845b912e10bef929d7fe5b9414c16ecdb1`)
    and installs via AnyKernel3 to `boot`.
  - PickleHik3 and the full-ROM/workflow builds are dropped; do not use them.
  - Staged locally at `~/guacamole-work/kernel-los18.1/`.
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

## Headless single-script plan (initial version implemented in `guacamole.sh`)

The phone has no screen, so the plan is **one headless script** at repo root
(`guacamole.sh`) as the only entry point for the whole rebuild. Planned steps:

| Step | What it does |
|---|---|
| `stage` | Download/verify OOS 9 zip, LOS 17.1 ROM/recovery, kernel/Magisk/vbmeta, OOS 10 firmware, GameHub APK; write/verify `~/guacamole-work/SHA256SUMS` |
| `build-kernel` | Trigger **GitHub Actions** kernel build (`gh workflow run`), wait, download artifacts, package/verify AnyKernel3 zip + boot image |
| `backup` | Save current `boot`/`dtbo`/`vbmeta` A+B, GPT, props (slot/unlock/battery) outside git |
| `flash-oos9` | Auto-extract OPS (`opscrypto.py`), EDL flash both slots with OOS 9 programmer, preserve `frp`/`devinfo`/`sec`/`ssd`/`keystore`/`misc` |
| `flash-oos10` | Fastboot flash OOS 10.3.5 full image set to both slots, wipe userdata/metadata after confirmation |
| `flash-lineage` | Flash LOS 17.1 recovery, headless recovery steps, format data, `adb sideload` ROM, wait for boot |
| `kernel-magisk` | AnyKernel3/boot flash, vbmeta disable verity/verification, Magisk install, verify + rollback on bootloop |
| `provision` | Wireless ADB, scrcpy helper, DroidSpaces + Debian 13 rootfs, Tailscale, SSH, server services, GameHub APK |
| `verify` | Collect props/uname/kernel config/dmesg/logcat, service checks, write `STATUS.md` |

Flags: `--dry-run`, `--yes` (still requires explicit wipe/format confirmation),
`--from` / `--only` to resume, logs in `~/guacamole-work/logs/`, state file,
never-touch guardrails. Secrets come from env/args and are never committed.

Implementation notes (2026-12-25 initial version):
- `kernel-magisk` patches `ndk-boot.img` **locally** with Magisk's own
  `boot_patch.sh` + host-arch `magiskboot` from the Magisk zip, then flashes the
  patched boot image + vbmeta to both slots over fastboot and auto-rolls back
  stock boot/vbmeta backups on boot timeout. This avoids needing the Lineage
  recovery menu on a screenless phone (guacamole keeps recovery in `boot`).
- `flash-lineage` flashes recovery to `boot`, formats via `fastboot -w`, and
  sideloads the ROM; it tries `adb reboot sideload` to enter sideload mode
  headlessly. If Lineage recovery stays on its menu instead, set
  `RECOVERY_SIDELOAD_HOOK` to a laptop script that selects
  "Apply update -> Apply from ADB" (e.g. via scrcpy/key injection).
- `provision` is partial: wireless ADB + optional `DROIDSPACES_APK` install;
  set `PROVISION_HOOK` for the Debian 13 rootfs/Tailscale/SSH/services work
  until Phase 4-5 is implemented in detail.
- `stage` downloads from archive.org / SourceForge / kernel repo release URLs
  (override with `*_URL` env vars if mirrors differ); `GAMEHUB_APK_URL` is
  unset because the trusted APK source is still an open decision.

**GitHub Actions for compiling (initial workflow added):**
- Kernel repo already has a working `.github/workflows/build.yml` (NDK Clang
  `r416183b` + GCC 4.9; last successful runs 2026-06-01).
- Added `.github/workflows/build-kernel.yml` in this repo to compile a selected
  `charan-gn/guacamole-droidspaces-kernel` ref against LineageOS 17.1,
  package `AnyKernel3-guacamole.zip` + `ndk-boot.img` + `SHA256SUMS`, and upload
  the `guacamole-kernel` artifact; `./guacamole.sh build-kernel` triggers it,
  waits, downloads, and verifies it. Not yet run from GitHub.
- Fallback ROM workflow: build `lineage-17.1-*-guacamole-signed.zip` from
  LineageOS 17.1 source if the archived ROM/recovery fails checksum/signature
  checks (not added yet).

## GameHub on LineageOS 17.1 (no GApps, todo)

- GameHub (`com.xiaoji.egggame`) provides PC/Steam game support (Wine/Box64) on
  Android; do not port ArmadaOS.
- No Play Store/GApps: sideload a trusted arm64 APK and check **Android 10**
  compatibility (use an older compatible GameHub version if the latest requires
  a newer Android).
- No phone screen: install/configure through the script + `scrcpy` virtual
  display from the laptop; external USB-C display only as fallback.
- Script step `gamehub` installs the APK, grants storage permissions, sets up
  runtime components; verify one user-owned game over scrcpy.

## Safety rules

- **Headless-only:** every step must work from the single script over
  USB/ADB/fastboot/EDL (plus `scrcpy` for GUI-only steps). Nothing may require
  the phone's broken screen.
- **Compile in CI:** kernel rebuilds and any fallback ROM build run on GitHub
  Actions; this laptop only verifies hashes and flashes downloaded artifacts.
- **Device will be fully wiped** (user explicitly authorized on 2026-12-25:
  "wipe everything that is currently on it"). Still confirm immediately before
  the wipe/format step in the script.
- **Never touch** via EDL: `frp`, `devinfo`, `sec`, `ssd`, `keystore`, `misc`;
  `userdata` is wiped only as part of the confirmed clean rebuild.
- Verify device model/projid, bootloader unlock state, active slot, and battery
  before any flash.
- Prefer fastboot/recovery over EDL when the phone is reachable.
- Keep stock `boot`/`dtbo`/`vbmeta` backups and checksums.
- Do not run destructive commands or format data without explicit confirmation.
- Use only trusted GameHub APK sources; verify signature/hash; user-owned games
  only.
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
