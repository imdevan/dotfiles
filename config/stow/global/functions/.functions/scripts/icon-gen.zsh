#!/usr/bin/env zsh

# Script: icon-gen
# Description: generate icon from svg images for ios and android
# Type: script
# Usage: icon-gen <logo.svg|png> [background.png|jpg|svg] [--ios] [--android] [-f]
#   background optional image file or color (name, hex, rgb(...), any magick color)
#              placed behind the logo on both icons; images are cover-fitted
#   --ios      only generate the iOS icon
#   --android  only generate the Play Store icon
#   -f         overwrite existing icons
#   ICON_BG=<color> iOS fallback when no background arg is given (default: white)
# Alias: icon-gen
#
# Outputs next to the logo:
#   <name>-ios-1024.png      1024x1024, RGB, no alpha, square (Xcode makes the smaller sizes)
#   <name>-android-512.png   512x512, 32-bit RGBA PNG, < 1 MB (Google Play store listing)

source "$HOME/.functions/shared/has_flag.sh"
source "$HOME/.functions/shared/validators.sh"
source "$HOME/.functions/shared/colors.sh"


# Render the logo centred on a transparent square canvas of the given size.
# SVGs are rasterised at high density so they stay sharp after resizing.
render_square() {
  local logo="$1" size="$2"
  shift 2
  local density=()
  [[ "${logo:l}" == *.svg ]] && density=(-density 1200)

  magick -background none "${density[@]}" "$logo" \
    -resize "${size}x${size}" \
    -gravity center -extent "${size}x${size}" \
    "$@"
}

gen_ios() {
  local logo="$1" out="$2" bg="$3"
  if [[ -f "$bg" ]]; then
    # Cover-fit the background image, composite the logo, then drop alpha.
    local density=()
    [[ "${bg:l}" == *.svg ]] && density=(-density 1200)
    render_square "$logo" 1024 miff:- |
      magick "${density[@]}" "$bg" -resize 1024x1024^ -gravity center -extent 1024x1024 \
        - -gravity center -composite \
        -alpha off -colorspace sRGB -type TrueColor "PNG24:$out"
  else
    # Flatten onto a solid color (arg, then ICON_BG, then white), drop alpha, force 8-bit RGB.
    render_square "$logo" 1024 \
      -background "${bg:-${ICON_BG:-white}}" -alpha remove -alpha off \
      -colorspace sRGB -type TrueColor \
      "PNG24:$out"
  fi
}

gen_android() {
  local logo="$1" out="$2" bg="$3"
  if [[ -f "$bg" ]]; then
    # Cover-fit the background image, then composite the logo on top.
    local density=()
    [[ "${bg:l}" == *.svg ]] && density=(-density 1200)
    render_square "$logo" 512 miff:- |
      magick "${density[@]}" "$bg" -resize 512x512^ -gravity center -extent 512x512 \
        - -gravity center -composite \
        -colorspace sRGB -strip "PNG32:$out"
  elif [[ -n "$bg" ]]; then
    # Solid color background behind the logo.
    render_square "$logo" 512 miff:- |
      magick -size 512x512 "xc:$bg" - -gravity center -composite \
        -colorspace sRGB -strip "PNG32:$out"
  else
    # Keep transparency, force 32-bit RGBA.
    render_square "$logo" 512 -colorspace sRGB -strip "PNG32:$out"
  fi

  local bytes=$(stat -c %s "$out")
  if ((bytes > 1024 * 1024)); then
    echo "${red}Warning: $out is $((bytes / 1024)) KB (Play Store max 1 MB)${reset}"
  fi
}

main() {
  # Drop flags so only positional args remain (zsh filter keeps paths with spaces intact).
  local args=("${(@)@:#-*}")
  one_arg_required "${args[@]}" || {
    echo "Usage: icon-gen <logo.svg|png> [background] [--ios] [--android] [-f]"
    return 1
  }

  local logo="${args[1]}"
  if [[ ! -f "$logo" ]]; then
    echo "${red}Error: file not found: $logo${reset}"
    return 1
  fi

  local bg="${args[2]}"
  if [[ -n "$bg" && ! -f "$bg" ]] && [[ -n "$(magick -size 1x1 "xc:$bg" null: 2>&1)" ]]; then
    echo "${red}Error: background is neither a file nor a valid color: $bg${reset}"
    return 1
  fi

  if ! command -v magick >/dev/null; then
    echo "${red}Error: imagemagick (magick) not installed${reset}"
    return 1
  fi

  # With neither platform flag, generate both.
  local do_ios=1 do_android=1
  if has_flag "--ios" "$@" || has_flag "--android" "$@"; then
    has_flag "--ios" "$@" || do_ios=0
    has_flag "--android" "$@" || do_android=0
  fi

  local base="${logo:r}"
  local -A outputs
  ((do_ios)) && outputs[ios]="${base}-ios-1024.png"
  ((do_android)) && outputs[android]="${base}-android-512.png"

  local platform out
  for platform out in "${(@kv)outputs}"; do
    if [[ -e "$out" ]] && ! has_flag "-f" "$@"; then
      echo "${red}Skipping $out (exists, use -f to overwrite)${reset}"
      continue
    fi
    "gen_$platform" "$logo" "$out" "$bg" || return 1
    echo "${green}✓${reset} $out ($(magick identify -format '%wx%h %[channels]' "$out"))"
  done
}

main "$@"
