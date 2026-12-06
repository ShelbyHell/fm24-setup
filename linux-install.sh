#!/usr/bin/env bash
# FM24 Real Names Fix & Toolkit for Linux (Steam/Proton), by FMScout / ShelbyHell.
# Usage: bash linux-install.sh

RES="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LNC=("FM24 Fix by FMScout.lnc" "FM24 Club Names by FMScout.lnc")
INNER="data/database/db"
FM_USER="Sports Interactive/Football Manager 2024"
APP_ID=2252570
SKIN_NAME="Buildup24 v2.fmf"
SKIN_URL="https://drive.usercontent.google.com/download?id=1yq95keqgnejXMPyGzVYZ9bYiWI3bxi6e&export=download"

FILES=(
  lnc/all/fake.lnc edt/permanent/fake.edt dbc/germany.dbc dbc/permanent/germany.dbc
  dbc/permanent/{1_japan_removed_clubs,brazil_kits,"forbidden names",italy,japan_fake,"j league non player"}.dbc
  dbc/permanent/language/{Licensing2,Licensing2_chn}.dbc dbc/permanent/{Licensing2,Licensing2_chn}.dbc
  lnc/all/{"acc Inter unlic 24","acmilan unlic 24","inter unlic 24","japanese names",lic_dan_swe_fra,"licensing club name_fm24",roma,nleague,"FM27 Fix by FMScout","FM27 Club Names by FMScout"}.lnc
)

# Canonical paths avoid processing Steam symlinks or shared Documents twice.
add_dir() {
  local -n entries="$1"
  local dir existing
  dir=$(cd -- "$2" 2>/dev/null && pwd -P) || return 1
  for existing in "${entries[@]}"; do
    [ "$existing" = "$dir" ] && return 0
  done
  entries+=("$dir")
}

check_running() {
  if ! command -v pgrep >/dev/null 2>&1; then
    echo "[ERROR] pgrep is required to check whether FM24 is running (install procps/procps-ng)."
    return 1
  fi
  if pgrep -ix 'fm(\.exe)?' >/dev/null 2>&1; then
    echo "[WARNING] Football Manager 2024 is running. Save your game, quit it and try again."
    return 1
  fi
}

find_libraries() {
  LIBS=()
  local steam lib
  for steam in "$HOME/.steam/steam" "$HOME/.steam/root" \
    "$HOME/.local/share/Steam" \
    "${XDG_DATA_HOME:-$HOME/.local/share}/Steam" \
    "$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam" \
    "$HOME/.var/app/com.valvesoftware.Steam/data/Steam"; do
    add_dir LIBS "$steam"
  done
  local roots=("${LIBS[@]}")
  for steam in "${roots[@]}"; do
    while IFS= read -r lib; do
      add_dir LIBS "$lib"
    done < <(sed -n 's/^[[:space:]]*"path"[[:space:]]*"\(.*\)".*/\1/p' "$steam/steamapps/libraryfolders.vdf" 2>/dev/null)
  done
}

resolve_db() {
  local p c v
  p=$(cd -- "$1" 2>/dev/null && pwd -P) || return 1
  if [[ "${p##*/}" =~ ^[0-9]{4}$ ]] && [ -d "$p/lnc" ]; then
    (cd -- "$p/.." && pwd -P)
    return 0
  fi
  for c in "$p" "$p/db" "$p/$INNER" "$p/database/data/db" \
    "$p/steamapps/common/Football Manager 2024/$INNER"; do
    for v in "$c"/[0-9][0-9][0-9][0-9]; do
      if [ -d "$v/lnc" ]; then echo "$c"; return 0; fi
    done
  done
  return 1
}

find_dbs() {
  DBS=()
  local lib d p
  if [ -n "${FM24_GAME_DIR:-}" ]; then
    d=$(resolve_db "$FM24_GAME_DIR") && add_dir DBS "$d"
  else
    find_libraries
    for lib in "${LIBS[@]}"; do
      d=$(resolve_db "$lib/steamapps/common/Football Manager 2024") || continue
      add_dir DBS "$d"
    done
    if [ ${#DBS[@]} -eq 0 ]; then
      echo "Football Manager 2024 not found automatically."
      read -rp "Paste the FM24 installation or database folder and press Enter: " p || return 1
      case "$p" in
        \"*\"|\'*\') p="${p:1:-1}" ;;
      esac
      [[ "$p" == "~/"* ]] && p="$HOME/${p:2}"
      d=$(resolve_db "$p") && add_dir DBS "$d"
    fi
  fi
  [ ${#DBS[@]} -gt 0 ] || { echo "[ERROR] No FM24 database folder found. Nothing changed."; return 1; }
}

find_user_dirs() {
  find_libraries
  USER_DIRS=() CACHE_DIRS=()
  local lib prefix user
  local prefixes=()
  for lib in "${LIBS[@]}"; do
    add_dir prefixes "$lib/steamapps/compatdata/$APP_ID/pfx"
  done
  [ -n "${WINEPREFIX:-}" ] && add_dir prefixes "$WINEPREFIX"
  for prefix in "${prefixes[@]}"; do
    for user in "$prefix/drive_c/users/"*; do
      add_dir USER_DIRS "$user/Documents/$FM_USER"
      add_dir USER_DIRS "$user/My Documents/$FM_USER"
      add_dir CACHE_DIRS "$user/AppData/Local/$FM_USER/Caches"
    done
  done
  add_dir USER_DIRS "$HOME/Documents/$FM_USER"
  add_dir USER_DIRS "${XDG_DATA_HOME:-$HOME/.local/share}/$FM_USER"
  add_dir CACHE_DIRS "${XDG_CACHE_HOME:-$HOME/.cache}/$FM_USER/Caches"
  add_dir CACHE_DIRS "${XDG_DATA_HOME:-$HOME/.local/share}/$FM_USER/Caches"
  if [ -n "${FM24_USER_DIR:-}" ]; then
    USER_DIRS=()
    add_dir USER_DIRS "$FM24_USER_DIR"
  fi
  if [ -n "${FM24_CACHE_DIR:-}" ]; then
    CACHE_DIRS=()
    add_dir CACHE_DIRS "$FM24_CACHE_DIR"
  fi
  return 0
}

require_user_dir() {
  find_user_dirs
  [ ${#USER_DIRS[@]} -gt 0 ] && return 0
  echo "[ERROR] No FM24 user folder found. Run the game once or set FM24_USER_DIR to your existing user data folder."
  return 1
}

apply_fix() {
  echo "Running Real Names & License Fix"
  check_running || return 1
  local l db v f changed=0 errors=0
  for l in "${LNC[@]}"; do
    [ -f "$RES/$l" ] || { echo "[ERROR] \"$l\" not found in $RES."; return 1; }
  done
  find_dbs || return 1
  for db in "${DBS[@]}"; do
    for v in "$db"/[0-9][0-9][0-9][0-9]; do
      [ -d "$v/lnc" ] || continue
      echo "[$v]"
      if ! mkdir -p -- "$v/lnc/all"; then errors=$((errors+1)); continue; fi
      for f in "${FILES[@]}"; do
        [ -e "$v/$f" ] || continue
        if rm -f -- "$v/$f"; then echo "  deleted $f"; changed=$((changed+1))
        else echo "  could not delete $f"; errors=$((errors+1)); fi
      done
      for l in "${LNC[@]}"; do
        cmp -s -- "$RES/$l" "$v/lnc/all/$l" && continue
        if cp -- "$RES/$l" "$v/lnc/all/"; then echo "  copied $l"; changed=$((changed+1))
        else echo "  could not copy $l"; errors=$((errors+1)); fi
      done
    done
  done
  if [ "$errors" -gt 0 ]; then
    echo "[ERROR] $errors file(s) could not be changed. Check write permissions for the installation folders."
    return 1
  fi
  echo "License fix complete ($changed changes). Start a NEW save for full effect."
}

install_skin() {
  echo "Installing Skin (Buildup24 v2)"
  require_user_dir || return 1
  local skins="${USER_DIRS[0]}/skins" tmp
  mkdir -p -- "$skins" || return 1
  if [ -f "$RES/$SKIN_NAME" ]; then
    cp -- "$RES/$SKIN_NAME" "$skins/" || return 1
  elif [ -f "$skins/$SKIN_NAME" ] && [ "$(stat -c%s -- "$skins/$SKIN_NAME")" -gt 1000000 ]; then
    echo "Skin $SKIN_NAME is already installed in $skins"
    return 0
  else
    command -v curl >/dev/null 2>&1 || { echo "[ERROR] Install curl to download the skin."; return 1; }
    tmp=$(mktemp "$skins/.buildup24.XXXXXX") || return 1
    echo "Downloading skin $SKIN_NAME..."
    if ! curl -fL --progress-bar -o "$tmp" "$SKIN_URL" || [ "$(stat -c%s -- "$tmp")" -le 1000000 ]; then
      rm -f -- "$tmp"
      echo "[ERROR] Could not download the skin. Download it manually from:"
      echo "https://drive.google.com/file/d/1yq95keqgnejXMPyGzVYZ9bYiWI3bxi6e/view"
      echo "and place it in: $skins"
      return 1
    fi
    if ! mv -- "$tmp" "$skins/$SKIN_NAME"; then rm -f -- "$tmp"; return 1; fi
  fi
  echo "Installed skin $SKIN_NAME in $skins"
}

clear_cache() {
  echo "Clearing Game Cache"
  check_running || return 1
  find_user_dirs
  if [ ${#CACHE_DIRS[@]} -eq 0 ]; then
    echo "Cache directory not found. Nothing to clear."
    [ -z "${FM24_CACHE_DIR:-}" ] && return 0
    return 1
  fi
  local c errors=0
  for c in "${CACHE_DIRS[@]}"; do
    if [ "${c##*/}" != "Caches" ]; then
      echo "[ERROR] Refusing to clear $c: the cache folder must be named Caches."
      errors=$((errors+1))
    elif find "$c" -mindepth 1 -maxdepth 1 -exec rm -rf -- {} +; then
      echo "Game cache cleared from $c"
    else
      errors=$((errors+1))
    fi
  done
  [ "$errors" -eq 0 ]
}

do_backup() {
  echo "Backup Saves & Tactics"
  require_user_dir || return 1
  command -v zip >/dev/null 2>&1 || { echo "[ERROR] Install zip to create backups."; return 1; }
  local docs="${USER_DIRS[0]}" dst archive item
  local items=()
  for item in games tactics shortlists views "editor data"; do
    [ -d "$docs/$item" ] && items+=("$item")
  done
  [ ${#items[@]} -gt 0 ] || { echo "No saves, tactics or other data found to back up."; return 1; }
  dst="$docs/Backups"
  mkdir -p -- "$dst" || return 1
  archive="$dst/FM24_Backup_$(date +%Y%m%d_%H%M%S).zip"
  [ ! -e "$archive" ] || { echo "[ERROR] Backup already exists: $archive. Try again in a second."; return 1; }
  if (cd -- "$docs" && zip -rq "$archive" "${items[@]}"); then
    echo "Backup created successfully: $archive"
  else
    rm -f -- "$archive"
    echo "[ERROR] Could not create backup."
    return 1
  fi
}

main() {
  local choice
  while true; do
    if [ -t 1 ] && [ -n "${TERM:-}" ] && [ "$TERM" != dumb ]; then clear; fi
    echo "==================================================================="
    echo "          Football Manager 2024 - All-in-One Toolkit (Linux)"
    echo "==================================================================="
    echo
    echo "  [1] Real Names & License Fix  (Competitions, Clubs, Awards, Teams)"
    echo "  [2] Install Skin              (Download & Install Buildup24 v2)"
    echo "  [3] Clear Game Cache          (Fix skin/graphic cache glitches)"
    echo "  [4] Backup Saves & Tactics    (Create zip backup of games/tactics)"
    echo "  [5] Full Setup (All-in-One)   (License Fix + Skin + Clear Cache)"
    echo
    echo "  -----------------------------------------------------------------"
    echo "  [0] Exit"
    echo "==================================================================="
    read -rp "Select an option [0-5]: " choice || return 0
    case "$choice" in
      1) apply_fix ;;
      2) install_skin ;;
      3) clear_cache ;;
      4) do_backup ;;
      5)
        if apply_fix && install_skin && clear_cache; then
          echo "FULL SETUP COMPLETE!"
        else
          echo "[ERROR] Full setup stopped. Resolve the error above and try again."
        fi
        ;;
      0) return 0 ;;
      *) echo "Invalid option." ;;
    esac
    read -rp "Press Enter to continue..." || return 0
  done
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then main; fi
