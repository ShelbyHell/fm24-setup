#!/bin/bash
# FM24 Real Names Fix & Toolkit for Mac, by FMScout / ShelbyHell.
# Usage: open Terminal, type "bash " (with a space), drag this file into the window and press Enter.

RES="$(cd "$(dirname "$0")" && pwd)"
LNC=("FM24 Fix by FMScout.lnc" "FM24 Club Names by FMScout.lnc")
INNER="data/database/db"
SKIN_NAME="Buildup24 v2.fmf"
SKIN_URL="https://drive.usercontent.google.com/download?id=1yq95keqgnejXMPyGzVYZ9bYiWI3bxi6e&export=download"

FILES=(
  lnc/all/fake.lnc edt/permanent/fake.edt dbc/germany.dbc dbc/permanent/germany.dbc
  dbc/permanent/{1_japan_removed_clubs,brazil_kits,"forbidden names",italy,japan_fake,"j league non player"}.dbc
  dbc/permanent/language/{Licensing2,Licensing2_chn}.dbc dbc/permanent/{Licensing2,Licensing2_chn}.dbc
  lnc/all/{"acc Inter unlic 24","acmilan unlic 24","inter unlic 24","japanese names",lic_dan_swe_fra,"licensing club name_fm24",roma,nleague,"FM27 Fix by FMScout","FM27 Club Names by FMScout"}.lnc
)

check_running() {
  if pgrep -f '/fm.app/Contents/MacOS/' >/dev/null 2>&1; then
    echo "[WARNING] Football Manager 2024 is running. Quit it and try again."
    read -rp "Press Enter to continue..."
  fi
}

resolve_db() {
  local p="${1%/}"
  for c in "$p" "$p/db" "$p/database/data/db" "$p/$INNER" "$p/steamapps/common/Football Manager 2024/$INNER" "$p/steamapps/common/Football Manager 2024/database/data/db"; do
    if [ -d "$c/2430" ]; then echo "$c"; return 0; fi
    if [ -d "$c/2400" ]; then echo "$c"; return 0; fi
  done
  return 1
}

find_dbs() {
  DBS=()
  STEAM="$HOME/Library/Application Support/Steam"
  libs=("$STEAM")
  while IFS= read -r l; do libs+=("$l"); done < <(sed -n 's/^[[:space:]]*"path"[[:space:]]*"\(.*\)".*/\1/p' "$STEAM/steamapps/libraryfolders.vdf" 2>/dev/null)
  for c in "${libs[@]/%//steamapps/common/Football Manager 2024}" "/Users/Shared/Epic Games/FootballManager2024" "/Applications/Football Manager 2024"; do
    d=$(resolve_db "$c") || continue
    [[ " ${DBS[*]} " == *" $d "* ]] || DBS+=("$d")
  done
  if [ ${#DBS[@]} -eq 0 ]; then
    echo "Football Manager 2024 not found automatically."
    echo "Drag the Football Manager 2024 folder into this window and press Enter:"
    read -r p
    p="${p%"${p##*[![:space:]]}"}"; p="${p//\\/}"; p="${p//\"/}"; p="${p//\'/}"
    d=$(resolve_db "$p") && DBS+=("$d")
  fi
}

apply_fix() {
  echo "==================================================================="
  echo "              Running Real Names & License Fix"
  echo "==================================================================="
  check_running
  for l in "${LNC[@]}"; do
    [ -f "$RES/$l" ] || { echo "[ERROR] \"$l\" not found in $RES."; return 1; }
  done
  find_dbs
  [ ${#DBS[@]} -eq 0 ] && { echo "No FM24 database folder found. Nothing changed."; return 1; }

  local changed=0 errors=0
  for db in "${DBS[@]}"; do
    for v in "$db"/[0-9][0-9][0-9][0-9]; do
      [ -d "$v/lnc" ] || continue
      echo "[$(basename "$v")]"
      for f in "${FILES[@]}"; do
        [ -e "$v/$f" ] || continue
        if rm -f "$v/$f" 2>/dev/null && [ ! -e "$v/$f" ]; then echo "  deleted $f"; changed=$((changed+1))
        else echo "  could not delete $f"; errors=$((errors+1)); fi
      done
      mkdir -p "$v/lnc/all" 2>/dev/null
      for l in "${LNC[@]}"; do
        cmp -s "$RES/$l" "$v/lnc/all/$l" && continue
        if cp "$RES/$l" "$v/lnc/all/" 2>/dev/null; then echo "  copied $l"; changed=$((changed+1))
        else echo "  could not copy $l"; errors=$((errors+1)); fi
      done
    done
  done
  echo
  if [ $errors -gt 0 ]; then
    echo "$errors file(s) could not be changed (Operation not permitted)."
    echo "Open System Settings > Privacy & Security > App Management, turn on Terminal, then run this again."
    return 1
  fi
  echo "License fix complete ($changed changes). Start a NEW save for full effect."
}

install_skin() {
  echo "==================================================================="
  echo "                Installing Skin (Buildup24 v2)"
  echo "==================================================================="
  local MAC_SKINS="$HOME/Library/Application Support/Sports Interactive/Football Manager 2024/skins"
  [ -d "$HOME/Documents/Sports Interactive/Football Manager 2024/skins" ] && MAC_SKINS="$HOME/Documents/Sports Interactive/Football Manager 2024/skins"

  mkdir -p "$MAC_SKINS" 2>/dev/null
  if [ -f "$RES/$SKIN_NAME" ]; then
    cp "$RES/$SKIN_NAME" "$MAC_SKINS/" && echo "  installed skin $SKIN_NAME from local folder"
  elif [ -f "$MAC_SKINS/$SKIN_NAME" ] && [ "$(stat -f%z "$MAC_SKINS/$SKIN_NAME" 2>/dev/null || echo 0)" -gt 1000000 ]; then
    echo "  skin $SKIN_NAME is already installed in $MAC_SKINS"
  else
    echo "Downloading skin $SKIN_NAME..."
    if curl -L --progress-bar -o "$MAC_SKINS/$SKIN_NAME" "$SKIN_URL"; then
      if [ "$(stat -f%z "$MAC_SKINS/$SKIN_NAME" 2>/dev/null || echo 0)" -gt 1000000 ]; then
        echo "  downloaded and installed skin $SKIN_NAME to $MAC_SKINS"
      else
        rm -f "$MAC_SKINS/$SKIN_NAME" 2>/dev/null
        echo "  failed to download skin. Download manually from Google Drive."
      fi
    else
      echo "  curl failed to download skin."
    fi
  fi
}

clear_cache() {
  echo "==================================================================="
  echo "                   Clearing Game Cache"
  echo "==================================================================="
  check_running
  local c="$HOME/Library/Application Support/Sports Interactive/Football Manager 2024/Caches"
  if [ -d "$c" ]; then
    rm -rf "$c"/* 2>/dev/null
    echo "Game cache cleared from $c"
  else
    echo "Cache directory not found: $c"
  fi
}

do_backup() {
  echo "==================================================================="
  echo "                 Backup Saves & Tactics"
  echo "==================================================================="
  local docs="$HOME/Library/Application Support/Sports Interactive/Football Manager 2024"
  [ -d "$HOME/Documents/Sports Interactive/Football Manager 2024" ] && docs="$HOME/Documents/Sports Interactive/Football Manager 2024"
  local dst="$docs/Backups"
  mkdir -p "$dst" 2>/dev/null
  local ts
  ts=$(date +%Y%m%d_%H%M%S)
  local zip="$dst/FM24_Backup_$ts.zip"
  echo "Creating backup archive in $zip..."
  (cd "$docs" && zip -rq "$zip" games tactics shortlists views "editor data" 2>/dev/null)
  if [ -f "$zip" ]; then
    echo "Backup created successfully: $zip"
  else
    echo "Could not create backup."
  fi
}

while true; do
  clear
  echo "==================================================================="
  echo "          Football Manager 2024 - All-in-One Toolkit (Mac)"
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
  read -rp "Select an option [0-5]: " choice
  case "$choice" in
    1) apply_fix; read -rp "Press Enter to continue..." ;;
    2) install_skin; read -rp "Press Enter to continue..." ;;
    3) clear_cache; read -rp "Press Enter to continue..." ;;
    4) do_backup; read -rp "Press Enter to continue..." ;;
    5)
       apply_fix
       install_skin
       clear_cache
       echo
       echo "==================================================================="
       echo "                 FULL SETUP COMPLETE!"
       echo "==================================================================="
       read -rp "Press Enter to continue..."
       ;;
    0) exit 0 ;;
    *) echo "Invalid option." ;;
  esac
done
