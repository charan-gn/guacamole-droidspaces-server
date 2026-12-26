#!/usr/bin/env bash
# guacamole.sh — single headless orchestrator for the OnePlus 7 Pro (guacamole)
# LineageOS 17.1 + DroidSpaces server rebuild.
#
# Every device interaction works over USB (ADB / fastboot / EDL), with scrcpy or
# a user-supplied hook for GUI-only recovery/menu steps. Flashing steps require
# explicit wipe confirmation even when --yes is passed.
#
# See README.md and TASKS.md for the full plan and never-touch list.

set -Eeuo pipefail
IFS=$'\n\t'

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
readonly SCRIPT_DIR
readonly SCRIPT_NAME="${0##*/}"

# ---------------------------------------------------------------------------
# Configuration (override with env vars; secrets must come from env/args only)
# ---------------------------------------------------------------------------
WORK_DIR="${GUACAMOLE_WORK_DIR:-$HOME/guacamole-work}"
LOGS_DIR="$WORK_DIR/logs"
STATE_FILE="$WORK_DIR/state.env"
MANIFEST="$WORK_DIR/SHA256SUMS"
BACKUP_DIR="$WORK_DIR/backup"
BACKUP_HASHES_FILE="$SCRIPT_DIR/backup-hashes.txt"
STATUS_FILE="$SCRIPT_DIR/STATUS.md"

# Artifact locations (README § Repos and local artifacts)
OOS9_ZIP="${OOS9_ZIP:-$WORK_DIR/oos9/guacamole_21_O.07_190512_unlocked.zip}"
OOS9_EXTRACTED_DIR="${OOS9_EXTRACTED_DIR:-$WORK_DIR/oos9/extracted}"
OOS10_DIR="${OOS10_DIR:-$HOME/external/home-backup/root-firmware}"
LOS_ROM="${LOS_ROM:-$WORK_DIR/lineageos171/lineage-17.1-20210214-nightly-guacamole-signed.zip}"
LOS_RECOVERY="${LOS_RECOVERY:-$WORK_DIR/lineageos171/lineage-17.1-20210214-recovery-guacamole.img}"
KERNEL_DIR="${KERNEL_DIR:-$WORK_DIR/kernel}"
KERNEL_ZIP="${KERNEL_ZIP:-$KERNEL_DIR/AnyKernel3-guacamole.zip}"
KERNEL_IMAGE="${KERNEL_IMAGE:-$KERNEL_DIR/Image.gz-dtb}"
KERNEL_BOOT_IMG="${KERNEL_BOOT_IMG:-$KERNEL_DIR/ndk-boot.img}"
MAGISK_ZIP="${MAGISK_ZIP:-$WORK_DIR/magisk/Magisk-v30.7.zip}"
MAGISK_PATCHED_BOOT="${MAGISK_PATCHED_BOOT:-$WORK_DIR/magisk/magisk_patched-boot.img}"
VBMETA_IMG="${VBMETA_IMG:-$KERNEL_DIR/vbmeta.img}"
DROIDSPACES_APK="${DROIDSPACES_APK:-}"
GAMEHUB_APK="${GAMEHUB_APK:-$WORK_DIR/gamehub/gamehub.apk}"

# Local tools (all overridable)
ADB="${ADB:-adb}"
FASTBOOT="${FASTBOOT:-fastboot}"
EDL_TOOL="${EDL_TOOL:-$HOME/pmedl-work/ultimate-unbrick-tool/edl.py}"
EDL_LOADER="${EDL_LOADER:-$HOME/pmedl-work/oos9-loader/prog_firehose_ddr.elf}"
OOS9_LOADER="${OOS9_LOADER:-$HOME/pmedl-work/oos9-loader/prog_firehose_ddr.elf}"
OOSCRYPTO_PY="${OOSCRYPTO_PY:-$HOME/pmedl-work/opscrypto/opscrypto.py}"

# Optional hook run on the laptop when Lineage recovery is waiting at its menu
# instead of being in ADB sideload mode (headless display/key injection).
RECOVERY_SIDELOAD_HOOK="${RECOVERY_SIDELOAD_HOOK:-}"
# Optional hook for the still-manual DroidSpaces/Tailscale/service provisioning.
PROVISION_HOOK="${PROVISION_HOOK:-}"

# Timeouts (seconds)
BOOT_TIMEOUT="${BOOT_TIMEOUT:-240}"
OOS10_BOOT_TIMEOUT="${OOS10_BOOT_TIMEOUT:-420}"
FASTBOOT_TIMEOUT="${FASTBOOT_TIMEOUT:-90}"
EDL_TIMEOUT="${EDL_TIMEOUT:-90}"

# Download URLs (prebuilt release v1.0 from charan-gn/guacamole-droidspaces-kernel)
KERNEL_RELEASE_BASE="${KERNEL_RELEASE_BASE:-https://github.com/charan-gn/guacamole-droidspaces-kernel/releases/download/v1.0}"
OOS9_URL="${OOS9_URL:-https://sourceforge.net/projects/oneplus-7pro-downgrade/files/Unbrick/guacamole_21_O.07_190512_unlocked.zip/download}"
LOS_ROM_URL="${LOS_ROM_URL:-https://archive.org/download/lineageos20210217/roms/guacamole/20210214/lineage-17.1-20210214-nightly-guacamole-signed.zip}"
LOS_RECOVERY_URL="${LOS_RECOVERY_URL:-https://archive.org/download/lineageos20210217/recovery/guacamole/20210214/lineage-17.1-20210214-recovery-guacamole.img}"
KERNEL_ZIP_URL="${KERNEL_ZIP_URL:-$KERNEL_RELEASE_BASE/AnyKernel3-guacamole.zip}"
KERNEL_IMAGE_URL="${KERNEL_IMAGE_URL:-$KERNEL_RELEASE_BASE/Image.gz-dtb}"
KERNEL_BOOT_URL="${KERNEL_BOOT_URL:-$KERNEL_RELEASE_BASE/ndk-boot.img}"
MAGISK_URL="${MAGISK_URL:-https://raw.githubusercontent.com/charan-gn/guacamole-droidspaces-kernel/main/Magisk-v30.7.zip}"
VBMETA_URL="${VBMETA_URL:-https://raw.githubusercontent.com/charan-gn/guacamole-droidspaces-kernel/main/vbmeta.img}"
GAMEHUB_APK_URL="${GAMEHUB_APK_URL:-}"

# Never write these via EDL/fastboot. userdata is wiped only after confirmation.
readonly NEVER_TOUCH_PARTS=(frp devinfo sec ssd keystore misc)
# Prebuilt kernel release v1.0 is used; no kernel compilation is required.
readonly STEPS=(stage backup flash-oos9 flash-oos10 flash-lineage kernel-magisk verify provision gamehub)

# Expected identities/sizes/hashes from README.md and the prebuilt v1.0 release.
readonly OOS9_SIZE=2704252320
readonly LOS_ROM_SIZE=776323255
readonly LOS_ROM_MD5=edb91d4b7ce1b1835e4f486cf1a9da41
readonly LOS_ROM_SHA1=3168c7d8063f7323fb276280c071b56cd1778caf
readonly LOS_RECOVERY_SIZE=100663296
readonly LOS_RECOVERY_MD5=b4c3474525e559f8c4dbba501d167d82
readonly LOS_RECOVERY_SHA1=4560f29ef431076c727cf433a14963e14a47eb3a
readonly MAGISK_SHA256=e0d32d2123532860f97123d927b1bb86c4e08e6fd8a48bfc6b5bee0afae9ebd5
readonly KERNEL_ZIP_SHA256=5b9ef9adeeb588b6cc5abe21804fee4c2b54f496850ebd881fe95956c736f620
readonly KERNEL_IMAGE_SHA256=4aa412e011319f3808b68a0f98bb2d13192b729b45c533300d4df2ab59b32477
readonly KERNEL_BOOT_SHA256=c139fbe9561cc725b7d48909ecc3896f0be4c4a6cc969bb818f39ba63321051a
readonly VBMETA_SHA256=14f649882169231943bb0d478a6b983574aa1a77b65fe18c79610e1b6ab1619c

# ---------------------------------------------------------------------------
# Options / global state
# ---------------------------------------------------------------------------
DRY_RUN=0
ASSUME_YES=0
COMMAND=""
FROM_STEP=""
ONLY_STEPS=""
CURRENT_STEP=""
LOG_FILE=""

# ---------------------------------------------------------------------------
# Output helpers
# ---------------------------------------------------------------------------
log()  { printf '[%s] %s\n' "$(date +%H:%M:%S)" "$*"; }
warn() { printf '[%s] WARN: %s\n' "$(date +%H:%M:%S)" "$*" >&2; }
die()  { printf '[%s] ERROR: %s\n' "$(date +%H:%M:%S)" "$*" >&2; exit 1; }

quote_cmd() {
  local out="" a
  for a in "$@"; do out+="$(printf '%q' "$a") "; done
  printf '%s' "${out% }"
}

# Run a command, or only print it in --dry-run mode.
run() {
  local s
  s="$(quote_cmd "$@")"
  if (( DRY_RUN )); then
    log "[dry-run] $s"
    return 0
  fi
  log "+ $s"
  "$@"
}

# Run a command with redirection (capture stdout/stderr to a file).
run_capture() {
  local file="$1"; shift
  if (( DRY_RUN )); then
    log "[dry-run] $(quote_cmd "$@") > $file 2>&1"
    return 0
  fi
  mkdir -p "$(dirname -- "$file")"
  log "+ $(quote_cmd "$@") > $file 2>&1"
  "$@" >"$file" 2>&1
}

# Run a shell snippet through sh -c (used only for EDL/opscrypto cwd changes).
run_sh() {
  if (( DRY_RUN )); then
    log "[dry-run] sh -c $(printf '%q' "$1")"
    return 0
  fi
  log "+ sh -c $(printf '%q' "$1")"
  sh -c "$1"
}

have_cmd() { command -v -- "$1" >/dev/null 2>&1; }

require_cmd() {
  local c="$1" hint="${2:-}"
  if have_cmd "$c"; then return 0; fi
  if (( DRY_RUN )); then
    warn "Missing command '$c' (dry-run continues)${hint:+ — $hint}"
    return 0
  fi
  die "Missing required command '$c'${hint:+ — $hint}"
}

require_file() {
  local f="$1" what="${2:-artifact}"
  if [[ -f "$f" ]]; then
    log "OK $what: $f"
    return 0
  fi
  if (( DRY_RUN )); then
    warn "Missing $what (dry-run continues): $f"
    return 0
  fi
  die "Missing $what: $f"
}

require_exec_file() {
  local f="$1" what="$2"
  if [[ -f "$f" ]]; then return 0; fi
  if (( DRY_RUN )); then warn "Missing $what (dry-run continues): $f"; return 0; fi
  die "Missing $what: $f"
}

# ---------------------------------------------------------------------------
# State file (outside git; last-wins key=value lines, shell-quoted values)
# ---------------------------------------------------------------------------
state_set() {
  local key="$1" val="$2" tmp
  if (( DRY_RUN )); then return 0; fi
  mkdir -p "$(dirname -- "$STATE_FILE")"
  touch "$STATE_FILE"
  tmp="$(mktemp "${STATE_FILE}.XXXXXX")"
  grep -v "^${key}=" "$STATE_FILE" > "$tmp" || true
  printf '%s=%q\n' "$key" "$val" >> "$tmp"
  mv "$tmp" "$STATE_FILE"
}

state_get() {
  local key="$1"
  [[ -f "$STATE_FILE" ]] || return 0
  # shellcheck disable=SC1090
  ( source "$STATE_FILE" >/dev/null 2>&1 || true; printf '%s' "${!key:-}" )
}

# ---------------------------------------------------------------------------
# Wipe confirmation and artifact verification
# ---------------------------------------------------------------------------
require_wipe_confirmation() {
  local expected="WIPE ALL DATA" answer=""
  if [[ "${GUACAMOLE_CONFIRM_WIPE:-}" == "$expected" ]]; then
    log "Destructive step confirmed via GUACAMOLE_CONFIRM_WIPE."
    return 0
  fi
  if (( DRY_RUN )); then
    log "[dry-run] would require typing exactly: $expected"
    return 0
  fi
  [[ -t 0 ]] || die "Refusing destructive step without a TTY. Set GUACAMOLE_CONFIRM_WIPE='$expected' only when you intend to wipe everything."
  printf '\n*** This erases Android data on the phone. Type exactly "%s" to continue: ' "$expected"
  IFS= read -r answer || true
  [[ "$answer" == "$expected" ]] || die "Wipe not confirmed; aborting before any destructive action."
  log "Wipe confirmed interactively."
}

file_sha256() { sha256sum -- "$1" | awk '{print $1}'; }
file_md5()    { md5sum -- "$1" | awk '{print $1}'; }
file_sha1()   { sha1sum -- "$1" | awk '{print $1}'; }
file_size()   { stat -c %s -- "$1"; }
canon_path()  { realpath -m -- "$1" 2>/dev/null || printf '%s' "$1"; }

manifest_lookup() {
  local p="$1"
  [[ -f "$MANIFEST" ]] || return 1
  awk -v p="$p" '$2 == p { print $1; exit }' "$MANIFEST"
}

verify_manifest_file() {
  local f="$1" what="${2:-$1}" p expected actual
  if [[ ! -f "$f" ]]; then
    if (( DRY_RUN )); then warn "Missing $what (dry-run continues): $f"; return 0; fi
    die "Missing $what: $f"
  fi
  p="$(canon_path "$f")"
  if [[ ! -f "$MANIFEST" ]]; then
    if (( DRY_RUN )); then warn "Manifest missing (dry-run continues): $MANIFEST"; return 0; fi
    die "Manifest missing: $MANIFEST — run '$SCRIPT_NAME stage' first."
  fi
  expected="$(manifest_lookup "$p" || true)"
  if [[ -z "$expected" ]]; then
    if (( DRY_RUN )); then warn "No manifest entry for $what (dry-run continues): $f"; return 0; fi
    die "No manifest entry for $what: $f — run '$SCRIPT_NAME stage' first."
  fi
  actual="$(file_sha256 "$f")"
  [[ "$actual" == "$expected" ]] || die "SHA256 mismatch for $what ($f): expected $expected, got $actual"
  log "Verified SHA256 $what: $actual"
}

# Verify sizes/hashes that are documented in README.md.
check_documented_hashes() {
  local f="$1" base size
  base="$(basename -- "$f")"
  size="$(file_size "$f")"
  case "$base" in
    guacamole_21_O.07_190512_unlocked.zip)
      [[ "$size" -eq "$OOS9_SIZE" ]] || die "Unexpected size for $base: $size (expected $OOS9_SIZE)"
      ;;
    lineage-17.1-20210214-nightly-guacamole-signed.zip)
      [[ "$size" -eq "$LOS_ROM_SIZE" ]] || die "Unexpected size for $base: $size (expected $LOS_ROM_SIZE)"
      [[ "$(file_md5 "$f")" == "$LOS_ROM_MD5" ]] || die "MD5 mismatch for $base"
      [[ "$(file_sha1 "$f")" == "$LOS_ROM_SHA1" ]] || die "SHA1 mismatch for $base"
      ;;
    lineage-17.1-20210214-recovery-guacamole.img)
      [[ "$size" -eq "$LOS_RECOVERY_SIZE" ]] || die "Unexpected size for $base: $size (expected $LOS_RECOVERY_SIZE)"
      [[ "$(file_md5 "$f")" == "$LOS_RECOVERY_MD5" ]] || die "MD5 mismatch for $base"
      [[ "$(file_sha1 "$f")" == "$LOS_RECOVERY_SHA1" ]] || die "SHA1 mismatch for $base"
      ;;
    Magisk-v30.7.zip)
      [[ "$(file_sha256 "$f")" == "$MAGISK_SHA256" ]] || die "SHA256 mismatch for $base"
      ;;
    AnyKernel3-guacamole.zip)
      if [[ "${ALLOW_OTHER_KERNEL:-0}" != "1" ]]; then
        [[ "$(file_sha256 "$f")" == "$KERNEL_ZIP_SHA256" ]] || die "SHA256 mismatch for $base (expected kernel release v1.0; set ALLOW_OTHER_KERNEL=1 only if you intentionally replaced it)"
      fi
      ;;
    Image.gz-dtb)
      if [[ "${ALLOW_OTHER_KERNEL:-0}" != "1" ]]; then
        [[ "$(file_sha256 "$f")" == "$KERNEL_IMAGE_SHA256" ]] || die "SHA256 mismatch for $base (expected kernel release v1.0; set ALLOW_OTHER_KERNEL=1 only if you intentionally replaced it)"
      fi
      ;;
    ndk-boot.img)
      if [[ "${ALLOW_OTHER_KERNEL:-0}" != "1" ]]; then
        [[ "$(file_sha256 "$f")" == "$KERNEL_BOOT_SHA256" ]] || die "SHA256 mismatch for $base (expected kernel release v1.0; set ALLOW_OTHER_KERNEL=1 only if you intentionally replaced it)"
      fi
      ;;
    vbmeta.img)
      if [[ "${ALLOW_OTHER_KERNEL:-0}" != "1" ]]; then
        [[ "$(file_sha256 "$f")" == "$VBMETA_SHA256" ]] || die "SHA256 mismatch for $base (expected kernel repo vbmeta.img; set ALLOW_OTHER_KERNEL=1 only if you intentionally replaced it)"
      fi
      ;;
  esac
}

verify_backup_present() {
  local missing=0
  [[ -f "$BACKUP_DIR/boot_a.img" ]] || missing=1
  [[ -f "$BACKUP_DIR/boot_b.img" ]] || missing=1
  if [[ "$missing" -eq 1 ]]; then
    if (( DRY_RUN )); then
      warn "Stock boot backup missing (dry-run continues): $BACKUP_DIR/boot_a.img / boot_b.img"
    elif [[ "${ALLOW_MISSING_BACKUP:-0}" == "1" ]]; then
      warn "ALLOW_MISSING_BACKUP=1: continuing without stock boot_a/boot_b backups"
    else
      die "Stock boot backups missing in $BACKUP_DIR. Run '$SCRIPT_NAME backup' first (or set ALLOW_MISSING_BACKUP=1 if you accept the risk)."
    fi
  fi
  return 0
}

# ---------------------------------------------------------------------------
# Device detection / safety checks
# ---------------------------------------------------------------------------
adb_state() {
  local st=""
  if ! have_cmd "$ADB"; then printf 'none'; return 0; fi
  st="$("$ADB" get-state 2>/dev/null || true)"
  case "$st" in
    device|recovery|sideload|unauthorized|offline) printf '%s' "$st"; return 0 ;;
  esac
  # Fallback for adb versions that do not report recovery/sideload via get-state
  "$ADB" devices 2>/dev/null | awk '
    NR > 1 && $2 == "sideload" { print "sideload"; found=1; exit }
    NR > 1 && $2 == "recovery" { rec=1 }
    NR > 1 && $2 == "device" { dev=1 }
    END { if (!found && rec) print "recovery"; else if (!found && dev) print "device"; else if (!found) print "none" }
  '
}

device_mode() {
  local st
  st="$(adb_state)"
  if [[ "$st" != "none" ]]; then printf '%s' "$st"; return 0; fi
  if have_cmd "$FASTBOOT" && [[ -n "$("$FASTBOOT" devices 2>/dev/null || true)" ]]; then
    printf 'fastboot'; return 0
  fi
  if have_cmd lsusb && lsusb 2>/dev/null | grep -qiE '05c6:9008'; then
    printf 'edl'; return 0
  fi
  printf 'none'
}

wait_adb_state() {
  local timeout="$1"; shift
  local wanted=" $* " i st
  if (( DRY_RUN )); then log "[dry-run] wait for adb state in:$wanted"; return 0; fi
  for ((i = 1; i <= timeout; i++)); do
    st="$(adb_state)"
    if [[ "$wanted" == *" $st "* ]]; then log "ADB state: $st"; return 0; fi
    sleep 1
  done
  return 1
}

wait_fastboot() {
  local timeout="${1:-$FASTBOOT_TIMEOUT}" i
  if (( DRY_RUN )); then log "[dry-run] wait for fastboot device"; return 0; fi
  for ((i = 1; i <= timeout; i++)); do
    if [[ -n "$("$FASTBOOT" devices 2>/dev/null || true)" ]]; then log "Fastboot device visible."; return 0; fi
    sleep 1
  done
  return 1
}

wait_edl() {
  local timeout="${1:-$EDL_TIMEOUT}" i
  if (( DRY_RUN )); then log "[dry-run] wait for EDL device 05c6:9008"; return 0; fi
  for ((i = 1; i <= timeout; i++)); do
    if have_cmd lsusb && lsusb 2>/dev/null | grep -qiE '05c6:9008'; then
      log "EDL device visible (05c6:9008)."; return 0
    fi
    sleep 1
  done
  return 1
}

wait_for_boot() {
  local timeout="$1" i val
  if (( DRY_RUN )); then log "[dry-run] wait for sys.boot_completed=1 (timeout ${timeout}s)"; return 0; fi
  for ((i = 1; i <= timeout; i++)); do
    if [[ "$(adb_state)" == "device" ]]; then
      val="$("$ADB" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r' | head -n1 || true)"
      if [[ "$val" == "1" ]]; then log "Android boot completed."; return 0; fi
    fi
    sleep 2
  done
  return 1
}

require_mode() {
  local mode known=0 want
  mode="$(device_mode)"
  for want in "$@"; do [[ "$mode" == "$want" ]] && known=1; done
  if [[ "$known" -eq 1 ]]; then return 0; fi
  if (( DRY_RUN )); then
    warn "Device mode is '$mode', expected [$*] (dry-run continues)"
    return 0
  fi
  die "Device mode is '$mode'; expected one of: $*"
}

enter_fastboot() {
  local mode
  mode="$(device_mode)"
  case "$mode" in
    fastboot) return 0 ;;
    adb|recovery|sideload)
      run "$ADB" reboot bootloader
      wait_fastboot || die "Phone did not appear in fastboot."
      ;;
    edl)
      if (( DRY_RUN )); then warn "Device in EDL; dry-run assumes fastboot transition"; return 0; fi
      die "Phone is in EDL; reset/boot it to fastboot first (EDL cannot enter fastboot over adb)."
      ;;
    *)
      if (( DRY_RUN )); then warn "No device visible; dry-run assumes fastboot"; return 0; fi
      die "No phone detected in adb/fastboot/EDL."
      ;;
  esac
}

enter_edl() {
  local mode
  mode="$(device_mode)"
  case "$mode" in
    edl) return 0 ;;
    adb|recovery|sideload)
      run "$ADB" reboot edl
      ;;
    fastboot)
      run "$FASTBOOT" oem edl
      ;;
    *)
      if (( DRY_RUN )); then warn "No device visible; dry-run assumes it can enter EDL"; return 0; fi
      die "No phone detected. Put it into EDL (05c6:9008) and retry."
      ;;
  esac
  if (( DRY_RUN )); then log "[dry-run] wait for EDL device"; return 0; fi
  wait_edl || die "Phone did not appear in EDL mode (05c6:9008)."
}

assert_unlocked() {
  local mode val
  mode="$(device_mode)"
  if (( DRY_RUN )); then
    log "[dry-run] would verify bootloader is unlocked (mode=$mode)"
    return 0
  fi
  case "$mode" in
    fastboot)
      val="$("$FASTBOOT" getvar unlocked 2>&1 | sed -n 's/^unlocked: //p' | head -n1 || true)"
      [[ "$val" == "yes" ]] || die "Bootloader is not unlocked (fastboot unlocked='$val')."
      ;;
    adb)
      val="$("$ADB" shell getprop ro.boot.flash.locked 2>/dev/null | tr -d '\r' | head -n1 || true)"
      [[ "$val" == "0" ]] || die "Bootloader lock state is not unlocked (ro.boot.flash.locked='$val')."
      ;;
    *)
      log "Bootloader unlock cannot be queried in '$mode'; relying on prior checks."
      ;;
  esac
  log "Bootloader unlocked verified ($mode)."
}

assert_guacamole() {
  local mode val=""
  mode="$(device_mode)"
  if (( DRY_RUN )); then
    log "[dry-run] would verify device identity is guacamole/OnePlus7Pro (mode=$mode)"
    return 0
  fi
  case "$mode" in
    adb|recovery|sideload)
      val="$("$ADB" shell 'getprop ro.product.device; getprop ro.product.vendor.device; getprop ro.build.product' 2>/dev/null | tr -d '\r' | awk 'NF {print; exit}' || true)"
      ;;
    fastboot)
      val="$("$FASTBOOT" getvar product 2>&1 | sed -n 's/^product: //p' | head -n1 || true)"
      ;;
    edl)
      val="$(state_get DEVICE_MODEL)"
      ;;
    *)
      die "No phone detected; cannot confirm it is a OnePlus 7 Pro (guacamole)."
      ;;
  esac
  case "$val" in
    guacamole|OnePlus7Pro|GM1911|GM1917)
      log "Device identity looks like OnePlus 7 Pro: $val"
      state_set DEVICE_MODEL "$val"
      ;;
    "")
      die "Could not read device identity (mode=$mode). Refusing to continue."
      ;;
    *)
      die "Device identity '$val' is not accepted as guacamole/OnePlus7Pro; refusing to touch it."
      ;;
  esac
}

warn_battery_if_low() {
  local level=""
  if (( DRY_RUN )); then log "[dry-run] would check battery level"; return 0; fi
  if [[ "$(adb_state)" == "device" ]]; then
    level="$("$ADB" shell dumpsys battery 2>/dev/null | awk '/ level:/ {print $2; exit}' | tr -d '\r' || true)"
  elif [[ "$(device_mode)" == "fastboot" ]]; then
    level="$("$FASTBOOT" getvar battery-voltage 2>&1 | sed -n 's/^battery-voltage: //p' | head -n1 || true)"
  fi
  if [[ "$level" =~ ^[0-9]+$ ]] && [[ "$level" -lt 20 ]]; then
    die "Battery too low ($level%); charge above 20% before flashing."
  fi
  [[ -n "$level" ]] && log "Battery check: $level"
  return 0
}

# ---------------------------------------------------------------------------
# EDL / helper wrappers
# ---------------------------------------------------------------------------
run_edl() {
  if [[ "$EDL_TOOL" == *.py ]]; then
    run python3 "$EDL_TOOL" "$@"
  else
    run "$EDL_TOOL" "$@"
  fi
}

never_touch_csv() {
  local IFS=, out
  out="${NEVER_TOUCH_PARTS[*]}"
  printf '%s' "$out"
}

# ---------------------------------------------------------------------------
# Step: stage
# ---------------------------------------------------------------------------
download_artifact() {
  local url="$1" dest="$2" label="$3"
  if [[ -f "$dest" ]]; then
    log "Already staged $label: $dest"
    return 0
  fi
  if [[ -z "$url" ]]; then
    if (( DRY_RUN )); then warn "Missing $label and no URL configured (dry-run continues): $dest"; return 0; fi
    die "Missing $label ($dest) and no URL configured; download it or set the URL env var."
  fi
  if (( DRY_RUN )); then
    log "[dry-run] curl -fL --retry 3 --continue-at - -o $dest.part $url"
    return 0
  fi
  mkdir -p "$(dirname -- "$dest")"
  log "Downloading $label: $url"
  require_cmd curl "needed to download $label"
  if ! curl -fL --retry 3 --continue-at - -o "$dest.part" "$url"; then
    die "Download failed for $label: $url"
  fi
  mv -f "$dest.part" "$dest"
}

stage() {
  local files=() f p hash prev tmp_manifest oos10_imgs=()
  if (( ! DRY_RUN )); then
    mkdir -p "$WORK_DIR" "$WORK_DIR/oos9" "$WORK_DIR/lineageos171" "$KERNEL_DIR" "$WORK_DIR/magisk" "$WORK_DIR/gamehub"
  fi
  require_cmd curl

  download_artifact "$OOS9_URL" "$OOS9_ZIP" "OOS 9.5.3 clean reset ZIP"
  download_artifact "$LOS_ROM_URL" "$LOS_ROM" "LineageOS 17.1 ROM"
  download_artifact "$LOS_RECOVERY_URL" "$LOS_RECOVERY" "LineageOS 17.1 recovery"
  download_artifact "$KERNEL_ZIP_URL" "$KERNEL_ZIP" "AnyKernel3 kernel zip"
  download_artifact "$KERNEL_BOOT_URL" "$KERNEL_BOOT_IMG" "custom kernel boot image (ndk-boot.img)"
  download_artifact "$KERNEL_IMAGE_URL" "$KERNEL_IMAGE" "kernel Image.gz-dtb"
  download_artifact "$MAGISK_URL" "$MAGISK_ZIP" "Magisk v30.7"
  download_artifact "$VBMETA_URL" "$VBMETA_IMG" "vbmeta.img"
  if [[ -n "$GAMEHUB_APK_URL" ]]; then
    download_artifact "$GAMEHUB_APK_URL" "$GAMEHUB_APK" "GameHub APK"
  fi

  # Local OOS 10 firmware base
  if [[ -d "$OOS10_DIR" ]]; then
    mapfile -t oos10_imgs < <(find "$OOS10_DIR" -maxdepth 3 -type f -name '*.img' 2>/dev/null | sort)
    if [[ "${#oos10_imgs[@]}" -eq 0 ]]; then
      if (( DRY_RUN )); then warn "No .img files in OOS10 dir (dry-run continues): $OOS10_DIR"; else die "No .img files found in OOS10 firmware dir: $OOS10_DIR"; fi
    fi
  else
    if (( DRY_RUN )); then warn "OOS10 firmware directory missing (dry-run continues): $OOS10_DIR"; else die "OOS10 firmware directory missing: $OOS10_DIR"; fi
  fi
  [[ -n "$GAMEHUB_APK" && ! -f "$GAMEHUB_APK" ]] && warn "GameHub APK not staged yet (optional): $GAMEHUB_APK (set GAMEHUB_APK_URL to fetch)"

  files=("$OOS9_ZIP" "$LOS_ROM" "$LOS_RECOVERY" "$KERNEL_ZIP" "$KERNEL_BOOT_IMG" "$KERNEL_IMAGE" "$MAGISK_ZIP" "$VBMETA_IMG")
  [[ -f "$GAMEHUB_APK" ]] && files+=("$GAMEHUB_APK")
  for f in "${oos10_imgs[@]}"; do files+=("$f"); done

  if (( DRY_RUN )); then
    log "[dry-run] would verify checksums and write manifest: $MANIFEST"
  else
    tmp_manifest="$(mktemp "$WORK_DIR/SHA256SUMS.XXXXXX")"
  fi

  local count=0 missing=0
  for f in "${files[@]}"; do
    if [[ ! -f "$f" ]]; then
      missing=$((missing + 1))
      if (( DRY_RUN )); then warn "Not present (dry-run skips hashing): $f"; continue; fi
      die "Required artifact missing: $f"
    fi
    check_documented_hashes "$f"
    hash="$(file_sha256 "$f")"
    p="$(canon_path "$f")"
    if [[ -f "$MANIFEST" ]]; then
      prev="$(manifest_lookup "$p" || true)"
      if [[ -n "$prev" && "$prev" != "$hash" ]]; then
        if [[ "${REFRESH_MANIFEST:-0}" == "1" ]]; then
          warn "Replacing changed manifest hash for $p (REFRESH_MANIFEST=1)"
        else
          die "Artifact changed since last manifest: $p (set REFRESH_MANIFEST=1 if intentional)"
        fi
      fi
    fi
    if (( DRY_RUN )); then
      log "[dry-run] manifest: $hash  $p"
    else
      printf '%s  %s\n' "$hash" "$p" >> "$tmp_manifest"
    fi
    count=$((count + 1))
  done
  log "Stage verification summary: $count artifact(s) hashed, $missing missing."
  if (( DRY_RUN )); then return 0; fi
  mv -f "$tmp_manifest" "$MANIFEST"
  log "Wrote manifest: $MANIFEST"
  state_set STAGE_COMPLETED "$(date -Iseconds)"
}

# ---------------------------------------------------------------------------
# Step: backup
# ---------------------------------------------------------------------------
backup_partition_adb() {
  local part="$1" out="$BACKUP_DIR/$part.img"
  if (( DRY_RUN )); then
    log "[dry-run] backup $part -> $out (adb root/su dd)"
    return 0
  fi
  if [[ "$("$ADB" shell id -u 2>/dev/null | tr -d '\r' | head -n1 || true)" == "0" ]]; then
    "$ADB" exec-out "dd if=/dev/block/by-name/$part bs=1048576 2>/dev/null" > "$out" || return 1
  else
    "$ADB" exec-out "su -c 'dd if=/dev/block/by-name/$part bs=1048576 2>/dev/null'" > "$out" || return 1
  fi
  [[ -s "$out" ]] || return 1
  log "Backed up $part ($(file_size "$out") bytes) via adb"
}

backup_partition_edl() {
  local part="$1" out="$BACKUP_DIR/$part.img"
  if (( DRY_RUN )); then
    log "[dry-run] backup $part -> $out (EDL read)"
    return 0
  fi
  require_file "$EDL_LOADER" "EDL loader"
  run_edl r "$part" "$out" --loader="$EDL_LOADER" --memory=ufs
  [[ -s "$out" ]]
}

backup() {
  local mode parts=(boot_a boot_b dtbo_a dtbo_b vbmeta_a vbmeta_b)
  local p out captured=0 manifest_tmp
  mode="$(device_mode)"
  if (( ! DRY_RUN )); then mkdir -p "$BACKUP_DIR"; fi
  log "Backup starting (device mode: $mode)"
  if [[ "$mode" == "none" ]] && (( ! DRY_RUN )); then
    die "No phone detected; connect it in adb, fastboot, or EDL to back up."
  fi

  # Props/metadata
  case "$mode" in
    adb|recovery|sideload)
      run_capture "$BACKUP_DIR/getprop.txt" "$ADB" shell getprop
      ;;
    fastboot)
      run_capture "$BACKUP_DIR/fastboot-getvar.txt" "$FASTBOOT" getvar all
      ;;
    edl)
      require_exec_file "$EDL_TOOL" "EDL tool"
      require_file "$EDL_LOADER" "EDL loader"
      run_capture "$BACKUP_DIR/gpt-printgpt.txt" python3 "$EDL_TOOL" printgpt --loader="$EDL_LOADER" --memory=ufs
      ;;
    *)
      log "[dry-run] would record getprop/getvar/printgpt metadata"
      ;;
  esac

  for p in "${parts[@]}"; do
    out="$BACKUP_DIR/$p.img"
    if [[ -s "$out" && "${FORCE_BACKUP:-0}" != "1" ]]; then
      log "Existing backup kept: $out"
      captured=$((captured + 1))
      continue
    fi
    case "$mode" in
      adb|recovery|sideload)
        if backup_partition_adb "$p"; then captured=$((captured + 1)); else rm -f -- "$out"; warn "Could not read $p via adb (no root or partition missing)"; fi
        ;;
      edl)
        if backup_partition_edl "$p"; then captured=$((captured + 1)); else rm -f -- "$out"; warn "Could not read $p via EDL"; fi
        ;;
      fastboot)
        if (( DRY_RUN )); then log "[dry-run] backup $p -> $out (needs adb root or EDL; fastboot cannot dump partitions)"; else warn "Fastboot cannot dump $p; use adb root or EDL for backups."; fi
        ;;
      *)
        if (( DRY_RUN )); then log "[dry-run] backup $p -> $out"; fi
        ;;
    esac
  done

  if (( DRY_RUN )); then
    log "[dry-run] would write $BACKUP_DIR/SHA256SUMS and $BACKUP_HASHES_FILE"
    return 0
  fi

  manifest_tmp="$(mktemp "$BACKUP_DIR/SHA256SUMS.XXXXXX")"
  if compgen -G "$BACKUP_DIR/*.img" >/dev/null; then
    ( cd "$BACKUP_DIR" && sha256sum -- *.img > "$manifest_tmp" )
  fi
  mv -f "$manifest_tmp" "$BACKUP_DIR/SHA256SUMS"
  {
    printf '# guacamole backup hashes — %s (mode: %s)\n' "$(date -Iseconds)" "$mode"
    printf '# Blobs live outside git in the backup directory; hashes only are committed.\n'
    if [[ -s "$BACKUP_DIR/SHA256SUMS" ]]; then cat "$BACKUP_DIR/SHA256SUMS"; fi
    for p in "${parts[@]}"; do
      [[ -f "$BACKUP_DIR/$p.img" ]] || printf '# MISSING %s.img\n' "$p"
    done
  } > "$BACKUP_HASHES_FILE"
  log "Wrote backup manifest: $BACKUP_DIR/SHA256SUMS and $BACKUP_HASHES_FILE ($captured blobs)"
  state_set BACKUP_DIR "$BACKUP_DIR"
  state_set BACKUP_COMPLETED "$(date -Iseconds)"
}

# ---------------------------------------------------------------------------
# Step: flash-oos9
# ---------------------------------------------------------------------------
flash_oos9() {
  local rawxml skip
  require_file "$OOS9_ZIP" "OOS 9.5.3 ZIP"
  verify_manifest_file "$OOS9_ZIP" "OOS 9.5.3 ZIP"
  require_exec_file "$EDL_TOOL" "EDL tool (set EDL_TOOL=...)"
  require_file "$OOS9_LOADER" "OOS 9 firehose loader (set OOS9_LOADER=...)"

  # Ensure OPS archive is decrypted/extracted (rawprogram*.xml + images).
  rawxml="$(find "$OOS9_EXTRACTED_DIR" -maxdepth 1 -type f -name 'rawprogram*.xml' 2>/dev/null | head -n1 || true)"
  if [[ -z "$rawxml" ]]; then
    require_exec_file "$OOSCRYPTO_PY" "opscrypto.py (set OOSCRYPTO_PY=... or pre-extract to OOS9_EXTRACTED_DIR)"
    if (( DRY_RUN )); then
      log "[dry-run] (cd $OOS9_EXTRACTED_DIR && python3 $OOSCRYPTO_PY decrypt $OOS9_ZIP)"
    else
      mkdir -p "$OOS9_EXTRACTED_DIR"
      run_sh "cd $(printf '%q' "$OOS9_EXTRACTED_DIR") && python3 $(printf '%q' "$OOSCRYPTO_PY") decrypt $(printf '%q' "$OOS9_ZIP")"
      rawxml="$(find "$OOS9_EXTRACTED_DIR" -maxdepth 1 -type f -name 'rawprogram*.xml' 2>/dev/null | head -n1 || true)"
      [[ -n "$rawxml" ]] || die "No rawprogram*.xml found after opscrypto decrypt in $OOS9_EXTRACTED_DIR"
    fi
  fi

  enter_edl
  assert_guacamole
  warn_battery_if_low
  require_wipe_confirmation

  skip="$(never_touch_csv)"
  log "EDL flashing OOS 9.5.3 to both slots; skipping never-touch partitions: $skip"
  # edl.py wl writes every partition referenced by rawprogram*.xml in the dir;
  # --skip enforces the never-touch guardrail at the tool level too.
  run_edl wl "$OOS9_EXTRACTED_DIR" --loader="$OOS9_LOADER" --memory=ufs --skip="$skip"
  state_set OOS9_FLASHED "$(date -Iseconds)"
  log "OOS 9.5.3 EDL write finished. Device may be reset with: $EDL_TOOL reset --memory=ufs"
}

# ---------------------------------------------------------------------------
# Step: flash-oos10
# ---------------------------------------------------------------------------
flash_oos10() {
  local oos10_imgs=() img part base
  local -A seen=()
  require_cmd find
  if [[ ! -d "$OOS10_DIR" ]]; then
    if (( DRY_RUN )); then
      warn "OOS10 directory missing (dry-run continues): $OOS10_DIR"
      log "[dry-run] would flash all *.img from $OOS10_DIR to both slots, then wipe userdata/metadata"
      require_wipe_confirmation
      return 0
    fi
    die "OOS10 firmware directory missing: $OOS10_DIR"
  fi
  mapfile -t oos10_imgs < <(find "$OOS10_DIR" -maxdepth 3 -type f -name '*.img' 2>/dev/null | sort)
  [[ "${#oos10_imgs[@]}" -gt 0 ]] || die "No .img files found in OOS10 firmware directory: $OOS10_DIR"

  for img in "${oos10_imgs[@]}"; do
    base="$(basename -- "$img")"
    part="${base%.img}"
    case "$part" in
      userdata) log "Skipping $base (userdata is wiped separately after confirmation)"; continue ;;
    esac
    if [[ " ${NEVER_TOUCH_PARTS[*]} " == *" $part "* ]]; then
      warn "Skipping never-touch partition image: $base"
      continue
    fi
    [[ -z "${seen[$part]:-}" ]] || die "Duplicate OOS10 image for partition '$part': ${seen[$part]} and $img"
    seen["$part"]="$img"
    verify_manifest_file "$img" "OOS10 $part image"
  done
  [[ -n "${seen[boot]:-}" ]] || die "OOS10 image set has no boot.img: $OOS10_DIR"

  enter_fastboot
  assert_guacamole
  assert_unlocked
  warn_battery_if_low
  require_wipe_confirmation

  local part_order
  mapfile -t part_order < <(printf '%s\n' "${!seen[@]}" | sort)
  for part in "${part_order[@]}"; do
    log "Fastboot flashing $part to both slots"
    run "$FASTBOOT" --slot=all flash "$part" "${seen[$part]}"
  done
  log "Wiping userdata/metadata for clean Android 10 base"
  run "$FASTBOOT" -w
  run "$FASTBOOT" erase metadata || warn "Could not erase metadata (may not exist on this build)"
  run "$FASTBOOT" reboot
  if (( DRY_RUN )); then
    log "[dry-run] wait for OOS 10 boot (sys.boot_completed=1, timeout ${OOS10_BOOT_TIMEOUT}s)"
  elif ! wait_for_boot "$OOS10_BOOT_TIMEOUT"; then
    if [[ "${SKIP_OOS10_BOOT_CHECK:-0}" == "1" ]]; then
      warn "OOS10 boot check timed out; continuing because SKIP_OOS10_BOOT_CHECK=1"
    else
      die "OOS10 did not reach sys.boot_completed=1 within ${OOS10_BOOT_TIMEOUT}s. Check fastboot/recovery reachability, then re-run with --from flash-lineage or set SKIP_OOS10_BOOT_CHECK=1."
    fi
  fi
  state_set OOS10_FLASHED "$(date -Iseconds)"
  log "OOS 10.3.5 flash complete."
}

# ---------------------------------------------------------------------------
# Step: flash-lineage
# ---------------------------------------------------------------------------
ensure_sideload_mode() {
  local st
  if (( DRY_RUN )); then
    log "[dry-run] ensure recovery is in ADB sideload mode (adb reboot sideload / hook fallback)"
    return 0
  fi
  st="$(adb_state)"
  if [[ "$st" == "sideload" ]]; then return 0; fi
  if [[ "$st" == "recovery" ]]; then
    log "Recovery visible; requesting sideload mode with 'adb reboot sideload'"
    "$ADB" reboot sideload >/dev/null 2>&1 || true
    if wait_adb_state 45 sideload; then return 0; fi
  fi
  if [[ -n "$RECOVERY_SIDELOAD_HOOK" ]]; then
    require_exec_file "$RECOVERY_SIDELOAD_HOOK" "RECOVERY_SIDELOAD_HOOK"
    log "Running RECOVERY_SIDELOAD_HOOK to enter ADB sideload mode"
    "$RECOVERY_SIDELOAD_HOOK" || die "RECOVERY_SIDELOAD_HOOK failed."
    wait_adb_state 45 sideload || die "Still not in sideload mode after hook."
    return 0
  fi
  st="$(adb_state)"
  die "Device is in '$st' state; Lineage recovery needs 'Apply update -> Apply from ADB' selected. Set RECOVERY_SIDELOAD_HOOK to automate menu input, or pre-select sideload mode."
}

flash_lineage() {
  local build_id kernel_ver
  require_file "$LOS_ROM" "LineageOS 17.1 ROM"
  require_file "$LOS_RECOVERY" "LineageOS 17.1 recovery"
  verify_manifest_file "$LOS_ROM" "LineageOS 17.1 ROM"
  verify_manifest_file "$LOS_RECOVERY" "LineageOS 17.1 recovery"
  verify_backup_present

  enter_fastboot
  assert_guacamole
  assert_unlocked
  warn_battery_if_low
  require_wipe_confirmation

  # guacamole has no dedicated recovery partition: Lineage recovery is flashed
  # to boot (official 17.1 A/B install flow).
  log "Flashing LineageOS 17.1 recovery to boot on both slots"
  run "$FASTBOOT" --slot=all flash boot "$LOS_RECOVERY"
  log "Formatting userdata/metadata for clean install"
  run "$FASTBOOT" -w
  run "$FASTBOOT" erase metadata || warn "Could not erase metadata (may not exist on this build)"
  log "Rebooting into Lineage recovery"
  run "$FASTBOOT" reboot

  if (( DRY_RUN )); then
    log "[dry-run] wait for adb state recovery/sideload"
    ensure_sideload_mode
    log "[dry-run] $ADB sideload $LOS_ROM"
    log "[dry-run] $ADB reboot"
    log "[dry-run] wait for sys.boot_completed=1"
    return 0
  fi

  wait_adb_state 90 recovery sideload || die "Phone did not appear in Lineage recovery over ADB."
  ensure_sideload_mode
  log "Sideloading LineageOS 17.1 ROM: $LOS_ROM"
  "$ADB" sideload "$LOS_ROM" || die "adb sideload failed; check recovery screen state (hook may be needed)."
  log "Sideload finished; rebooting system"
  "$ADB" reboot >/dev/null 2>&1 || true
  wait_for_boot "$BOOT_TIMEOUT" || die "LineageOS did not reach sys.boot_completed=1 within ${BOOT_TIMEOUT}s."
  build_id="$("$ADB" shell getprop ro.build.display.id 2>/dev/null | tr -d '\r' | head -n1 || true)"
  kernel_ver="$("$ADB" shell uname -a 2>/dev/null | tr -d '\r' | head -n1 || true)"
  state_set LINEAGE_BUILD "$build_id"
  state_set LINEAGE_KERNEL "$kernel_ver"
  state_set LINEAGE_FLASHED "$(date -Iseconds)"
  log "LineageOS 17.1 booted: build='$build_id' kernel='$kernel_ver'"
}

# ---------------------------------------------------------------------------
# Step: kernel-magisk
# ---------------------------------------------------------------------------
# Patch a boot image locally using Magisk's own boot_patch.sh + host arch
# magiskboot from the official Magisk APK/zip (no local kernel compilation).
magisk_patch_boot() {
  local boot_in="$1" magisk_zip="$2" boot_out="$3"
  local host_abi host_bin tmp rc
  case "$(uname -m)" in
    x86_64|amd64) host_abi="x86_64" ;;
    aarch64|arm64) host_abi="arm64-v8a" ;;
    *) die "Unsupported host architecture for Magisk boot patching: $(uname -m)" ;;
  esac
  if (( DRY_RUN )); then
    log "[dry-run] unzip $magisk_zip -> temp; run boot_patch.sh $boot_in with host $host_abi magiskboot; write $boot_out"
    return 0
  fi
  require_cmd unzip
  tmp="$(mktemp -d "$WORK_DIR/.magisk-patch.XXXXXX")"
  # shellcheck disable=SC2064
  trap "rm -rf -- $(printf '%q' "$tmp")" RETURN
  unzip -q "$magisk_zip" 'lib/*' 'assets/boot_patch.sh' 'assets/util_functions.sh' 'assets/stub.apk' -d "$tmp"
  host_bin="$tmp/lib/$host_abi/libmagiskboot.so"
  [[ -f "$host_bin" ]] || die "Magisk package lacks host magiskboot: $host_bin"
  cp -f "$host_bin" "$tmp/magiskboot"
  cp -f "$tmp/lib/arm64-v8a/libmagiskinit.so" "$tmp/magiskinit"
  cp -f "$tmp/lib/arm64-v8a/libmagisk.so" "$tmp/magisk"
  cp -f "$tmp/lib/arm64-v8a/libinit-ld.so" "$tmp/init-ld"
  cp -f "$tmp/assets/stub.apk" "$tmp/stub.apk"
  cp -f "$tmp/assets/boot_patch.sh" "$tmp/boot_patch.sh"
  cp -f "$tmp/assets/util_functions.sh" "$tmp/util_functions.sh"
  cp -f "$boot_in" "$tmp/boot.img"
  chmod +x "$tmp/magiskboot"
  log "Patching boot image with Magisk (host $host_abi magiskboot, target arm64 ramdisk)"
  set +e
  ( cd "$tmp" && BOOTMODE=false bash boot_patch.sh boot.img ) >"$tmp/patch.log" 2>&1
  rc=$?
  set -e
  if [[ "$rc" -ne 0 || ! -s "$tmp/new-boot.img" ]]; then
    tail -n 40 "$tmp/patch.log" >&2 || true
    die "Magisk boot patching failed (log above)."
  fi
  mkdir -p "$(dirname -- "$boot_out")"
  cp -f "$tmp/new-boot.img" "$boot_out"
  log "Magisk-patched boot image written: $boot_out ($(file_size "$boot_out") bytes)"
}

collect_kernel_config() {
  local out="$1"
  if (( DRY_RUN )); then
    log "[dry-run] collect kernel config -> $out"
    return 0
  fi
  [[ "$(adb_state)" == "device" ]] || return 1
  if [[ "$("$ADB" shell id -u 2>/dev/null | tr -d '\r' | head -n1 || true)" == "0" ]]; then
    "$ADB" exec-out 'zcat /proc/config.gz 2>/dev/null' > "$out" || true
  else
    "$ADB" exec-out 'su -c "zcat /proc/config.gz 2>/dev/null"' > "$out" || true
  fi
  [[ -s "$out" ]]
}

check_kernel_config_file() {
  local cfg="$1" missing=0 flag
  local required=(
    CONFIG_NAMESPACES CONFIG_PID_NS CONFIG_IPC_NS CONFIG_UTS_NS
    CONFIG_TUN CONFIG_VETH CONFIG_BLK_DEV_LOOP
    CONFIG_DEVTMPFS CONFIG_DEVTMPFS_MOUNT
    CONFIG_CGROUP_DEVICE CONFIG_CGROUP_PIDS
    CONFIG_NF_TABLES CONFIG_NETFILTER_XT_TARGET_MASQUERADE
  )
  if [[ ! -s "$cfg" ]]; then
    warn "Kernel config not readable (missing $cfg); cannot verify required flags."
    return 2
  fi
  for flag in "${required[@]}"; do
    if grep -q "^${flag}=y" "$cfg"; then
      log "Kernel config OK: ${flag}=y"
    else
      warn "Kernel config MISSING: ${flag}=y"
      missing=1
    fi
  done
  if grep -q '^CONFIG_ANDROID_PARANOID_NETWORK=y' "$cfg"; then
    warn "Kernel config must NOT enable CONFIG_ANDROID_PARANOID_NETWORK"
    missing=1
  else
    log "Kernel config OK: CONFIG_ANDROID_PARANOID_NETWORK disabled"
  fi
  return "$missing"
}

collect_hardware_snapshot() {
  local dir="$1"
  if (( DRY_RUN )); then
    log "[dry-run] collect hardware snapshot -> $dir"
    return 0
  fi
  mkdir -p "$dir"
  "$ADB" shell getprop > "$dir/getprop.txt" 2>&1 || true
  "$ADB" shell uname -a > "$dir/uname.txt" 2>&1 || true
  "$ADB" shell dmesg > "$dir/dmesg.txt" 2>&1 || true
  "$ADB" shell logcat -d -t 1000 > "$dir/logcat.txt" 2>&1 || true
  "$ADB" shell 'pm list packages | grep -E "xiaoji|droidspaces|magisk|tailscale" || true' > "$dir/packages.txt" 2>&1 || true
  "$ADB" shell 'df -h 2>/dev/null; echo ---; dumpsys battery 2>/dev/null | head -30; echo ---; dumpsys wifi 2>/dev/null | head -20; echo ---; dumpsys bluetooth_manager 2>/dev/null | head -10' > "$dir/hardware.txt" 2>&1 || true
}

rollback_boot() {
  local boot_a="$BACKUP_DIR/boot_a.img" boot_b="$BACKUP_DIR/boot_b.img" boot_use=""
  warn "Attempting rollback to stock boot/vbmeta backups from $BACKUP_DIR"
  if (( DRY_RUN )); then
    log "[dry-run] fastboot flash boot_a/boot_b and vbmeta_a/b from backups, then reboot"
    return 0
  fi
  if [[ "$(device_mode)" != "fastboot" ]]; then
    if [[ "$(adb_state)" == "device" || "$(adb_state)" == "recovery" || "$(adb_state)" == "sideload" ]]; then
      "$ADB" reboot bootloader >/dev/null 2>&1 || true
    fi
    if ! wait_fastboot 45; then
      die "Rollback needs fastboot but device is unreachable. Use EDL/button combos per README recovery notes. Backups: $BACKUP_DIR"
    fi
  fi
  if [[ -f "$boot_a" ]]; then boot_use="$boot_a"; elif [[ -f "$boot_b" ]]; then boot_use="$boot_b"; fi
  if [[ -n "$boot_use" ]]; then
    run "$FASTBOOT" flash boot_a "$boot_use"
    if [[ -f "$boot_b" ]]; then run "$FASTBOOT" flash boot_b "$boot_b"; else run "$FASTBOOT" flash boot_b "$boot_use"; fi
    if [[ -f "$BACKUP_DIR/vbmeta_a.img" ]]; then run "$FASTBOOT" flash vbmeta_a "$BACKUP_DIR/vbmeta_a.img"; fi
    if [[ -f "$BACKUP_DIR/vbmeta_b.img" ]]; then run "$FASTBOOT" flash vbmeta_b "$BACKUP_DIR/vbmeta_b.img"; fi
    run "$FASTBOOT" reboot
    warn "Rollback images flashed. Phone should boot stock/system again; inspect logs in $LOGS_DIR"
  else
    die "No stock boot_a/boot_b backup found in $BACKUP_DIR; cannot roll back automatically."
  fi
}

kernel_magisk() {
  local boot_to_flash cfg_dir cfg_file cfg_rc=0
  require_file "$KERNEL_BOOT_IMG" "custom kernel boot image (ndk-boot.img)"
  require_file "$MAGISK_ZIP" "Magisk v30.7"
  require_file "$VBMETA_IMG" "vbmeta.img"
  verify_manifest_file "$KERNEL_BOOT_IMG" "custom kernel boot image"
  verify_manifest_file "$MAGISK_ZIP" "Magisk v30.7"
  verify_manifest_file "$VBMETA_IMG" "vbmeta.img"
  verify_backup_present

  if [[ -f "$MAGISK_PATCHED_BOOT" && "${FORCE_MAGISK_PATCH:-0}" != "1" ]]; then
    log "Using existing Magisk-patched boot image: $MAGISK_PATCHED_BOOT"
  else
    magisk_patch_boot "$KERNEL_BOOT_IMG" "$MAGISK_ZIP" "$MAGISK_PATCHED_BOOT"
  fi
  boot_to_flash="$MAGISK_PATCHED_BOOT"

  enter_fastboot
  assert_guacamole
  assert_unlocked
  warn_battery_if_low

  log "Disabling AVB verity/verification via vbmeta on both slots"
  run "$FASTBOOT" --disable-verity --disable-verification --slot=all flash vbmeta "$VBMETA_IMG"
  log "Flashing custom kernel + Magisk (patched boot image) to both slots"
  run "$FASTBOOT" --slot=all flash boot "$boot_to_flash"
  log "Rebooting to verify custom kernel boot"
  run "$FASTBOOT" reboot

  if (( DRY_RUN )); then
    log "[dry-run] wait for boot; on timeout rollback stock boot/vbmeta backups"
    log "[dry-run] verify uname, Magisk root, kernel config flags, hardware snapshot"
    return 0
  fi

  if ! wait_for_boot "$BOOT_TIMEOUT"; then
    warn "Custom kernel boot did not complete within ${BOOT_TIMEOUT}s."
    if [[ "${AUTO_ROLLBACK:-1}" == "1" ]]; then rollback_boot; fi
    exit 1
  fi
  log "Custom kernel booted: $("$ADB" shell uname -a 2>/dev/null | tr -d '\r' | head -n1 || true)"

  # Magisk root check (informational; unrooted recovery of stub may need first app launch)
  local su_out
  su_out="$("$ADB" shell 'su -c id 2>/dev/null || su -v 2>/dev/null || true' | tr -d '\r' | head -n2 || true)"
  if [[ -n "$su_out" ]]; then
    log "Magisk/root check: $su_out"
    state_set MAGISK_ROOT_CHECK "$su_out"
  else
    warn "Magisk su check returned nothing yet (Magisk stub may need one app launch)."
    state_set MAGISK_ROOT_CHECK "not-confirmed"
  fi

  collect_hardware_snapshot "$LOGS_DIR/kernel-check-$(date +%Y%m%d-%H%M%S)"
  cfg_dir="$LOGS_DIR"
  cfg_file="$cfg_dir/kernel-config-$(date +%Y%m%d-%H%M%S).txt"
  if collect_kernel_config "$cfg_file"; then
    set +e
    check_kernel_config_file "$cfg_file"
    cfg_rc=$?
    set -e
    state_set KERNEL_CONFIG_FILE "$cfg_file"
    state_set KERNEL_CONFIG_CHECK "$cfg_rc"
    if [[ "$cfg_rc" -ne 0 ]]; then
      die "Kernel config verification failed (see warnings above and $cfg_file)."
    fi
  else
    warn "Could not read /proc/config.gz; skipping automated kernel config flag check."
    state_set KERNEL_CONFIG_CHECK "unreadable"
  fi
  state_set KERNEL_FLASHED "$(date -Iseconds)"
}

# ---------------------------------------------------------------------------
# Step: verify
# ---------------------------------------------------------------------------
write_status_file() {
  local out_dir="$1" build_id kernel_ver cfg_file cfg_note manifest_block seq_note
  build_id="$(state_get LINEAGE_BUILD)"
  kernel_ver="$(state_get LINEAGE_KERNEL)"
  cfg_file="$(state_get KERNEL_CONFIG_FILE)"
  manifest_block="(no manifest present yet)"
  if [[ -f "$MANIFEST" ]]; then manifest_block="$(cat "$MANIFEST")"; fi
  seq_note=""
  for s in "${STEPS[@]}"; do
    if [[ -n "$(state_get "STEP_${s}" || true)" ]]; then
      seq_note+="- ${s}: $(state_get "STEP_${s}")"$'\n'
    fi
  done
  [[ -n "$seq_note" ]] || seq_note="- (state file has no completed steps yet)"$'\n'

  if (( DRY_RUN )); then
    log "[dry-run] would write $STATUS_FILE"
    return 0
  fi
  {
    cat <<EOF
# STATUS — OnePlus 7 Pro (guacamole) rebuild

Generated: $(date -Iseconds)
Generated by: \`$SCRIPT_NAME verify\`

## Device

- Model/identity: $(state_get DEVICE_MODEL)
- LineageOS build: ${build_id:-unknown}
- Kernel: ${kernel_ver:-unknown}

## Flash sequence / state

$seq_note
## Artifact manifest (\`$MANIFEST\`)

\`\`\`
$manifest_block
\`\`\`

## Kernel config verification

- Config file: ${cfg_file:-not collected}
- Result: $(state_get KERNEL_CONFIG_CHECK)
- Expected flags: NAMESPACES, PID_NS, IPC_NS, UTS_NS, TUN, VETH, BLK_DEV_LOOP,
  DEVTMPFS, DEVTMPFS_MOUNT, CGROUP_DEVICE, CGROUP_PIDS, NF_TABLES,
  NETFILTER_XT_TARGET_MASQUERADE; CONFIG_ANDROID_PARANOID_NETWORK unset.

## Verification outputs

- Collected logs directory for this run: \`$out_dir\`
- Device props, uname, dmesg, logcat, packages, hardware, and service checks
  are saved there. Review them before considering the phone production-ready.

## Known issues / remaining work

- DroidSpaces container/service provisioning (Debian 13, Navidrome, Jellyfin,
  code-server, AdGuard Home, Tailscale) is scaffolded in \`provision\`; set
  \`PROVISION_HOOK\` or complete those steps per README Phase 4-5.
- GameHub must still be validated on Android 10 without GApps; use scrcpy.
- See Open decision tasks in README.md (rclone, Tailscale tailnet, GameHub test
  game, LAN/DHCP fallback).
EOF
  } > "$STATUS_FILE"
  log "Wrote $STATUS_FILE"
}

verify() {
  local out_dir build_id kernel_ver su_out cfg_file
  local ts; ts="$(date +%Y%m%d-%H%M%S)"
  out_dir="$LOGS_DIR/verify-$ts"
  require_mode device
  if (( ! DRY_RUN )); then mkdir -p "$out_dir"; fi
  if (( DRY_RUN )); then
    log "[dry-run] verify booted ADB device, collect getprop/uname/config/dmesg/logcat/services into $out_dir"
    write_status_file "$out_dir"
    return 0
  fi

  wait_for_boot 5 || die "Phone is not booted with USB debugging authorized (sys.boot_completed != 1)."
  collect_hardware_snapshot "$out_dir"
  build_id="$("$ADB" shell getprop ro.build.display.id 2>/dev/null | tr -d '\r' | head -n1 || true)"
  kernel_ver="$("$ADB" shell uname -a 2>/dev/null | tr -d '\r' | head -n1 || true)"
  log "Build: $build_id"
  log "Kernel: $kernel_ver"
  state_set LINEAGE_BUILD "$build_id"
  state_set LINEAGE_KERNEL "$kernel_ver"

  cfg_file="$out_dir/kernel-config.txt"
  if collect_kernel_config "$cfg_file"; then
    local cfg_rc=0
    set +e
    check_kernel_config_file "$cfg_file" > "$out_dir/kernel-config-check.txt" 2>&1
    cfg_rc=$?
    set -e
    cat "$out_dir/kernel-config-check.txt"
    state_set KERNEL_CONFIG_CHECK "$cfg_rc"
    state_set KERNEL_CONFIG_FILE "$cfg_file"
  else
    warn "Could not read kernel config from /proc/config.gz"
    state_set KERNEL_CONFIG_CHECK "unreadable"
  fi

  su_out="$("$ADB" shell 'su -c id 2>/dev/null || true' | tr -d '\r' | head -n1 || true)"
  printf '%s\n' "root check: ${su_out:-not-confirmed}" > "$out_dir/root-check.txt"
  "$ADB" shell 'getprop | grep -iE "wifi|bluetooth|usb|boot" | head -80' > "$out_dir/hardware-props.txt" 2>&1 || true
  "$ADB" shell 'ss -ltn 2>/dev/null || netstat -ltn 2>/dev/null || true' > "$out_dir/listening-ports.txt" 2>&1 || true

  write_status_file "$out_dir"
  state_set VERIFY_COMPLETED "$(date -Iseconds)"
  log "Verification logs saved to $out_dir"
}

# ---------------------------------------------------------------------------
# Step: provision
# ---------------------------------------------------------------------------
provision() {
  local ip
  require_mode device
  if (( DRY_RUN )); then
    log "[dry-run] adb tcpip 5555; record wlan0 IP for wireless ADB"
    log "[dry-run] install DroidSpaces APK (if DROIDSPACES_APK set)"
    log "[dry-run] deploy Debian 13 rootfs, enable systemd/SSH/Tailscale via DroidSpaces + PROVISION_HOOK"
    log "[dry-run] install base tools and server services (Navidrome/Jellyfin/code-server/AdGuard Home)"
    if [[ -n "$PROVISION_HOOK" ]]; then log "[dry-run] run PROVISION_HOOK=$PROVISION_HOOK"; fi
    return 0
  fi
  wait_for_boot 5 || die "Phone is not booted with USB debugging authorized."

  log "Enabling ADB over TCP port 5555 (LAN fallback)"
  "$ADB" tcpip 5555 || warn "adb tcpip 5555 failed (continuing)"
  sleep 2
  ip="$("$ADB" shell "ip -4 -o addr show wlan0 2>/dev/null | awk '{print \$4}'" 2>/dev/null | cut -d/ -f1 | tr -d '\r' | head -n1 || true)"
  if [[ -n "$ip" ]]; then
    state_set WIRELESS_ADB_IP "$ip"
    log "Wireless ADB: adb connect $ip:5555"
  else
    warn "Could not determine phone Wi-Fi IP; connect on LAN manually later."
  fi

  if [[ -n "$DROIDSPACES_APK" ]]; then
    if [[ -f "$DROIDSPACES_APK" ]]; then
      if [[ -f "$MANIFEST" ]]; then verify_manifest_file "$DROIDSPACES_APK" "DroidSpaces APK"; else warn "No manifest entry check for DroidSpaces APK (manifest missing)"; fi
      log "Installing DroidSpaces APK"
      "$ADB" install -r "$DROIDSPACES_APK" || die "Failed to install DroidSpaces APK."
      state_set DROIDSPACES_INSTALLED "$(date -Iseconds)"
    else
      warn "DROIDSPACES_APK is set but missing: $DROIDSPACES_APK"
    fi
  else
    warn "DROIDSPACES_APK not set; skipping DroidSpaces app install (Phase 4 todo)."
  fi

  if [[ -n "$PROVISION_HOOK" ]]; then
    require_exec_file "$PROVISION_HOOK" "PROVISION_HOOK"
    log "Running PROVISION_HOOK: $PROVISION_HOOK"
    "$PROVISION_HOOK" || die "PROVISION_HOOK failed."
    state_set PROVISION_HOOK_DONE "$(date -Iseconds)"
  else
    warn "DroidSpaces Debian 13 rootfs/Tailscale/SSH/server services are not automated yet; set PROVISION_HOOK to a script that performs README Phase 4-5 over ADB/SSH."
    state_set PROVISION_PARTIAL "wireless-adb-only:$(date -Iseconds)"
  fi
  state_set PROVISION_COMPLETED "$(date -Iseconds)"
  log "Provision step finished (see warnings above for remaining Phase 4-5 items)."
}

# ---------------------------------------------------------------------------
# Step: gamehub
# ---------------------------------------------------------------------------
gamehub() {
  local pkg="com.xiaoji.egggame" perm
  require_mode device
  require_file "$GAMEHUB_APK" "GameHub APK"
  verify_manifest_file "$GAMEHUB_APK" "GameHub APK"
  if (( DRY_RUN )); then
    log "[dry-run] $ADB install -r $GAMEHUB_APK"
    log "[dry-run] grant storage/media permissions to $pkg; launch via monkey; use scrcpy for GUI setup"
    return 0
  fi
  wait_for_boot 5 || die "Phone is not booted with USB debugging authorized."
  log "Installing GameHub APK"
  "$ADB" install -r "$GAMEHUB_APK" || die "GameHub APK install failed (check Android 10 compatibility)."
  for perm in \
    android.permission.READ_EXTERNAL_STORAGE \
    android.permission.WRITE_EXTERNAL_STORAGE \
    android.permission.RECORD_AUDIO; do
    "$ADB" shell pm grant "$pkg" "$perm" 2>/dev/null || true
  done
  "$ADB" shell dumpsys package "$pkg" | grep -m1 versionName || true
  log "Launching GameHub on the virtual display (connect with scrcpy from the laptop)"
  "$ADB" shell monkey -p "$pkg" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1 || warn "Could not launch GameHub automatically; launch over scrcpy."
  state_set GAMEHUB_INSTALLED "$(date -Iseconds)"
  log "GameHub installed. Verify one user-owned game interactively over scrcpy."
}

# ---------------------------------------------------------------------------
# Step: detect (Phase 0 helper, not part of 'all')
# ---------------------------------------------------------------------------
detect() {
  local mode
  require_cmd lsusb "optional: shows USB IDs (Android MTP 18d1:4ee1, EDL 05c6:9008)"
  mode="$(device_mode)"
  log "Detected device mode: $mode"
  if (( DRY_RUN )); then
    log "[dry-run] would run: adb devices -l; fastboot devices; lsusb"
    return 0
  fi
  have_cmd "$ADB" && run "$ADB" devices -l || true
  have_cmd "$FASTBOOT" && run "$FASTBOOT" devices || true
  have_cmd lsusb && lsusb | grep -iE '18d1|05c6|oneplus|google' || true
  case "$mode" in
    adb|recovery|sideload)
      "$ADB" shell getprop ro.product.device 2>/dev/null | tr -d '\r' || true
      "$ADB" shell getprop ro.build.display.id 2>/dev/null | tr -d '\r' || true
      "$ADB" shell getprop ro.boot.flash.locked 2>/dev/null | tr -d '\r' || true
      ;;
    fastboot)
      "$FASTBOOT" getvar product 2>&1 | sed -n 's/^product: /product: /p' || true
      "$FASTBOOT" getvar unlocked 2>&1 | sed -n 's/^unlocked: /unlocked: /p' || true
      "$FASTBOOT" getvar current-slot 2>&1 | sed -n 's/^current-slot: /current-slot: /p' || true
      ;;
    edl)
      require_exec_file "$EDL_TOOL" "EDL tool"
      require_file "$EDL_LOADER" "EDL loader"
      run_edl printgpt --loader="$EDL_LOADER" --memory=ufs
      ;;
  esac
}

# ---------------------------------------------------------------------------
# CLI / runner
# ---------------------------------------------------------------------------
usage() {
  cat <<EOF
Usage: $SCRIPT_NAME [COMMAND] [options]

Commands:
  stage           Download/verify prebuilt kernel/ROM/Magisk/OOS9 + hash OOS10; write \$WORK_DIR/SHA256SUMS
  backup          Save boot/dtbo/vbmeta A+B backups and props outside git
  flash-oos9      EDL flash clean OOS 9.5.3 (requires explicit wipe confirmation)
  flash-oos10     Fastboot flash OOS 10.3.5 firmware base, wipe userdata/metadata
  flash-lineage   Flash LineageOS 17.1 recovery, format data, sideload ROM
  kernel-magisk   Patch boot with Magisk locally, flash kernel+Magisk+vbmeta, verify
  verify          Collect props/kernel config/logs, write STATUS.md
  provision       Post-boot setup (wireless ADB, DroidSpaces/Tailscale/services)
  gamehub         Install/launch GameHub APK, grant permissions
  detect          Phase 0 helper: detect mode, identity, slot, unlock state
  all             Run all steps in order (stage ... gamehub)

Options:
  -n, --dry-run   Print every action without touching phone/artifacts
  -y, --yes       Assume yes for non-destructive prompts (NEVER bypasses wipe confirmation)
      --from STEP Run 'all' starting at STEP
      --only LIST Comma-separated subset of steps to run
  -h, --help      Show this help

Wipe confirmation:
  Interactive: type exactly "WIPE ALL DATA" when prompted.
  Non-interactive: set GUACAMOLE_CONFIRM_WIPE='WIPE ALL DATA' (deliberate env only).
  --yes does not bypass this.

Environment overrides:
  GUACAMOLE_WORK_DIR (~/guacamole-work), OOS9_ZIP, OOS10_DIR, LOS_ROM, LOS_RECOVERY,
  KERNEL_DIR, MAGISK_ZIP, VBMETA_IMG, GAMEHUB_APK, EDL_TOOL, EDL_LOADER, OOS9_LOADER,
  OOSCRYPTO_PY, RECOVERY_SIDELOAD_HOOK, PROVISION_HOOK,
  DROIDSPACES_APK, GAMEHUB_APK_URL, ALLOW_OTHER_KERNEL,
  TAILSCALE_AUTHKEY (never written to git).
  See script header for full list of URLs/paths and tuning variables.
EOF
}

init_logging() {
  if (( DRY_RUN )); then
    LOG_FILE=""
    return 0
  fi
  mkdir -p "$LOGS_DIR"
  LOG_FILE="$LOGS_DIR/guacamole-$(date +%Y%m%d-%H%M%S).log"
  exec > >(tee -a "$LOG_FILE") 2>&1
  log "Logging to $LOG_FILE"
}

on_err() {
  local rc=$? line="$1"
  warn "FAILED at line $line (step: ${CURRENT_STEP:-none}, rc=$rc)"
  if [[ -n "$CURRENT_STEP" && "$DRY_RUN" -eq 0 ]]; then
    state_set "STEP_${CURRENT_STEP}" "failed:$(date -Iseconds)"
  fi
  exit "$rc"
}

command_exists_step() {
  local s
  for s in "${STEPS[@]}"; do [[ "$s" == "$1" ]] && return 0; done
  return 1
}

run_step() {
  local step="$1"
  CURRENT_STEP="$step"
  log "================================================================"
  log "STEP: $step"
  log "================================================================"
  state_set CURRENT_STEP "$step"
  case "$step" in
    stage)          stage ;;
    backup)         backup ;;
    flash-oos9)     flash_oos9 ;;
    flash-oos10)    flash_oos10 ;;
    flash-lineage)  flash_lineage ;;
    kernel-magisk)  kernel_magisk ;;
    verify)         verify ;;
    provision)      provision ;;
    gamehub)        gamehub ;;
    *) die "Unknown step: $step" ;;
  esac
  state_set "STEP_${step}" "done:$(date -Iseconds)"
  log "STEP COMPLETE: $step"
}

resolve_all_steps() {
  local out=() s base wanted
  if [[ -n "$ONLY_STEPS" ]]; then
    local IFS=','
    local requested=()
    # shellcheck disable=SC2206
    requested=($ONLY_STEPS)
    for s in "${requested[@]}"; do
      # trim spaces
      s="${s// /}"
      [[ -z "$s" ]] && continue
      command_exists_step "$s" || die "Unknown step in --only: $s"
    done
    for s in "${STEPS[@]}"; do
      for wanted in "${requested[@]}"; do
        wanted="${wanted// /}"
        if [[ "$s" == "$wanted" ]]; then out+=("$s"); fi
      done
    done
  else
    out=("${STEPS[@]}")
  fi
  if [[ -n "$FROM_STEP" ]]; then
    command_exists_step "$FROM_STEP" || die "Unknown step in --from: $FROM_STEP"
    local found=0 filtered=()
    for s in "${out[@]}"; do
      if [[ "$s" == "$FROM_STEP" ]]; then found=1; fi
      if [[ "$found" -eq 1 ]]; then filtered+=("$s"); fi
    done
    [[ "$found" -eq 1 ]] || die "--from $FROM_STEP is not included in the selected steps"
    out=("${filtered[@]}")
  fi
  ((${#out[@]} > 0)) || die "No steps selected."
  printf '%s\n' "${out[@]}"
}

main() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      -n|--dry-run) DRY_RUN=1; shift ;;
      -y|--yes) ASSUME_YES=1; shift ;;
      --from)
        [[ $# -ge 2 ]] || die "--from requires a step name"
        FROM_STEP="$2"; shift 2
        ;;
      --from=*) FROM_STEP="${1#*=}"; shift ;;
      --only)
        [[ $# -ge 2 ]] || die "--only requires a comma-separated step list"
        ONLY_STEPS="$2"; shift 2
        ;;
      --only=*) ONLY_STEPS="${1#*=}"; shift ;;
      -h|--help) usage; exit 0 ;;
      --) shift; break ;;
      -*) die "Unknown option: $1 (try --help)" ;;
      *)
        if [[ -z "$COMMAND" ]]; then COMMAND="$1"; else die "Unexpected argument: $1 (try --help)"; fi
        shift
        ;;
    esac
  done

  if [[ -z "$COMMAND" ]]; then
    if [[ -n "$FROM_STEP" || -n "$ONLY_STEPS" ]]; then COMMAND="all"; else usage; exit 2; fi
  fi

  if [[ "$COMMAND" == "detect" ]]; then
    if [[ -n "$FROM_STEP" || -n "$ONLY_STEPS" ]]; then die "--from/--only only apply to 'all'"; fi
    init_logging
    detect
    return 0
  fi

  if [[ "$COMMAND" != "all" ]]; then
    if [[ -n "$FROM_STEP" || -n "$ONLY_STEPS" ]]; then die "--from/--only require the 'all' command"; fi
    command_exists_step "$COMMAND" || { usage; die "Unknown command: $COMMAND"; }
    init_logging
    trap 'on_err "$LINENO"' ERR
    run_step "$COMMAND"
    if [[ -n "$LOG_FILE" ]]; then log "Log saved: $LOG_FILE"; fi
    return 0
  fi

  local steps=() s steps_text
  steps_text="$(resolve_all_steps)"
  mapfile -t steps <<< "$steps_text"
  [[ "${#steps[@]}" -gt 0 ]] || die "No steps selected."
  init_logging
  trap 'on_err "$LINENO"' ERR
  local planned
  planned="$(IFS=' '; printf '%s' "${steps[*]}")"
  IFS=$'\n\t' log "Planned steps: $planned"
  for s in "${steps[@]}"; do
    run_step "$s"
  done
  if [[ -n "$LOG_FILE" ]]; then log "Log saved: $LOG_FILE"; fi
}

main "$@"
