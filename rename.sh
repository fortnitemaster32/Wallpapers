#!/usr/bin/env bash
set -euo pipefail

# Extensions to treat as images (case-insensitive matching is enabled below)
IMAGE_EXTS=("jpg" "jpeg" "png" "webp" "gif" "bmp" "tif" "tiff" "avif")
shopt -s nocasematch nullglob

is_image_file() {
  local fname="$1"
  local ext="${fname##*.}"
  [[ "$fname" == *.* ]] || return 1
  for allowed in "${IMAGE_EXTS[@]}"; do
    if [[ "$ext" == "$allowed" ]]; then
      return 0
    fi
  done
  return 1
}

# Collect existing used indices from wallpaper_<number>.<ext>
declare -A used_indices=()
max_index=-1

for file in *; do
  [[ -f "$file" ]] || continue
  if [[ "$file" =~ ^wallpaper_([0-9]+)\.([^.]+)$ ]]; then
    idx="${BASH_REMATCH[1]}"
    ext="${BASH_REMATCH[2]}"
    if is_image_file "x.${ext}"; then
      # Normalize leading zeros if any (e.g., 00 -> 0)
      num=$((10#$idx))
      used_indices["$num"]=1
      if ((num > max_index)); then
        max_index=$num
      fi
    fi
  fi
done

# Collect candidate files to rename (excludes the script itself and already-conforming wallpapers)
candidates=()
for file in *; do
  [[ -f "$file" ]] || continue
  [[ "$file" == "${BASH_SOURCE[0]##*/}" ]] && continue
  is_image_file "$file" || continue

  if [[ "$file" =~ ^wallpaper_([0-9]+)\.([^.]+)$ ]]; then
    # Already named wallpaper_<number>.<ext>; leave untouched
    continue
  fi

  candidates+=("$file")
done

if ((${#candidates[@]} == 0)); then
  echo "No new image files to rename."
  exit 0
fi

# Helper to find the lowest unused index starting from 0
next_available_index() {
  local n=0
  while [[ -n "${used_indices[$n]:-}" ]]; do
    ((n++))
  done
  echo "$n"
}

for file in "${candidates[@]}"; do
  ext="${file##*.}"
  # Lowercase extension for consistency; remove ',,' if you want original casing
  ext_clean="${ext,,}"
  target_idx="$(next_available_index)"
  target_name="wallpaper_${target_idx}.${ext_clean}"

  mv -n -- "$file" "$target_name"
  used_indices["$target_idx"]=1
  echo "Renamed: '$file' -> '$target_name'"
done
