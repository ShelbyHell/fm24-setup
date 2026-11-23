#!/bin/bash
# FM24 Real Names Fix for Mac, by FMScout.
# Usage: open Terminal, type "bash " (with a space), drag this file into the window and press Enter.
#        Optional: bash mac-install.sh "/path/to/Football Manager 2024"
# Keep it in the same folder as "FM24 Fix by FMScout.lnc" and "FM24 Club Names by FMScout.lnc".
RES="$(cd "$(dirname "$0")" && pwd)"
LNC=("FM24 Fix by FMScout.lnc" "FM24 Club Names by FMScout.lnc")
INNER="data/database/db"

FILES=(
  lnc/all/fake.lnc edt/permanent/fake.edt dbc/germany.dbc dbc/permanent/germany.dbc
  dbc/permanent/{1_japan_removed_clubs,brazil_kits,"forbidden names",italy,japan_fake,"j league non player"}.dbc
  dbc/permanent/language/{Licensing2,Licensing2_chn}.dbc dbc/permanent/{Licensing2,Licensing2_chn}.dbc
  lnc/all/{"acc Inter unlic 24","acmilan unlic 24","inter unlic 24","japanese names",lic_dan_swe_fra,"licensing club name_fm24",roma,nleague}.lnc
)

for l in "${LNC[@]}"; do
  [ -f "$RES/$l" ] || { echo "\"$l\" must be in the same folder as this file. Extract the whole zip first. Nothing was changed."; exit 1; }
done
if pgrep -f '/fm.app/Contents/MacOS/' >/dev/null 2>&1; then echo "Football Manager 2024 is running. Quit it and try again."; exit 3; fi

# Resolve a folder to the db folder
resolve() {
  local p="${1%/}"
  for c in "$p" "$p/db" "$p/database/data/db" "$p/$INNER" "$p/steamapps/common/Football Manager 2024/$INNER" "$p/steamapps/common/Football Manager 2024/database/data/db"; do
    if [ -d "$c/2430" ]; then echo "$c"; return 0; fi
    if [ -d "$c/2400" ]; then echo "$c"; return 0; fi
  done
  return 1
}

DBS=()
if [ -n "$1" ]; then
  d=$(resolve "$1") && DBS+=("$d")
else
  STEAM="$HOME/Library/Application Support/Steam"
  libs=("$STEAM")
  while IFS= read -r l; do libs+=("$l"); done < <(sed -n 's/^[[:space:]]*"path"[[:space:]]*"\(.*\)".*/\1/p' "$STEAM/steamapps/libraryfolders.vdf" 2>/dev/null)
  for c in "${libs[@]/%//steamapps/common/Football Manager 2024}" "/Users/Shared/Epic Games/FootballManager2024" "/Applications/Football Manager 2024"; do
    d=$(resolve "$c") || continue
    [[ " ${DBS[*]} " == *" $d "* ]] || DBS+=("$d")
  done
fi
if [ ${#DBS[@]} -eq 0 ]; then
  echo "Football Manager 2024 not found."
  echo "Drag the Football Manager 2024 folder into this window and press Enter:"
  read -r p
  p="${p%"${p##*[![:space:]]}"}"; p="${p//\\/}"; p="${p//\"/}"; p="${p//\'/}"
  d=$(resolve "$p") && DBS+=("$d")
fi
[ ${#DBS[@]} -eq 0 ] && { echo "No FM24 database folder found. Nothing was changed."; exit 2; }

changed=0; errors=0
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

# Skin Installation (Buildup24 v2)
echo
echo "===== Skin Installation ====="
SKIN_NAME="Buildup24 v2.fmf"
SKIN_URL="https://drive.usercontent.google.com/download?id=1yq95keqgnejXMPyGzVYZ9bYiWI3bxi6e&export=download"
MAC_SKINS="$HOME/Library/Application Support/Sports Interactive/Football Manager 2024/skins"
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
      echo "  failed to download skin. You can download it manually:"
      echo "  https://drive.google.com/file/d/1yq95keqgnejXMPyGzVYZ9bYiWI3bxi6e/view?usp=sharing"
    fi
  else
    echo "  curl failed. You can download the skin manually:"
    echo "  https://drive.google.com/file/d/1yq95keqgnejXMPyGzVYZ9bYiWI3bxi6e/view?usp=sharing"
  fi
fi

echo
if [ $errors -gt 0 ]; then
  echo "$errors file(s) could not be changed (Operation not permitted)."
  echo "Open System Settings > Privacy & Security > App Management, turn on Terminal, then run this again."
  exit 4
fi
[ $changed -eq 0 ] && echo "Already fixed. Nothing to change." || echo "Done: $changed change(s). Start a NEW save for the full fix."
exit 0
