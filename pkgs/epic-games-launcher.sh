# The Nix wrapper supplies the verified seed and FHS runner.
# Only this user's copy is mutable; never update the Nix store.
set -euo pipefail
if (( EUID == 0 )); then
  echo "Run Epic Games Launcher as your normal user, not root." >&2
  exit 1
fi
umask 077
install_dir="${XDG_DATA_HOME:-$HOME/.local/share}/duskwire/epic-games-launcher"
image="$install_dir/EpicGamesLauncher-x86_64.AppImage"
stamp="$install_dir/source-url"
endpoint="https://launcher-public-service-prod06.ol.epicgames.com/launcher/api/installer/download/EpicGamesLauncher-x86_64.AppImage"
force=false
if [[ "${1:-}" == "--refresh-appimage" ]]; then
  force=true
  shift
fi
mkdir -p "$install_dir"
exec 9>"$install_dir/update.lock"
flock 9

# Stage all replacements on the same filesystem. A failed download cannot
# overwrite the previously installed launcher.
tmp="$(mktemp -d "$install_dir/.update.XXXXXXXX")"
trap 'rm -rf -- "$tmp"' EXIT

valid_image() {
  [[ -s "$1" ]] &&
    [[ "$(od -An -tx1 -N11 "$1" | tr -d ' \n')" == 7f454c4602010100414902 ]] &&
    [[ "$(od -An -tx1 -j18 -N2 "$1" | tr -d ' \n')" == 3e00 ]]
}

install_image() {
  chmod 700 "$tmp/launcher" &&
    mv -f -- "$tmp/launcher" "$image" &&
    printf '%s\n' "$1" > "$tmp/url" &&
    mv -f -- "$tmp/url" "$stamp"
}

if ! valid_image "$image"; then
  cp -- "$EPIC_SEED" "$tmp/launcher"
  install_image "$EPIC_SEED_URL"
fi

# The official stable download endpoint redirects to an immutable
# versioned CDN URL. Check on launch, without downloading on every launch.
if latest="$(curl --disable --proto '=https' --proto-redir '=https' \
    --fail --silent --show-error --location --max-redirs 5 \
    --head --max-time 12 --output /dev/null \
    --write-out '%{url_effective}' "$endpoint")"; then
  latest="${latest%%\?*}"
  # Accept only Epic's Linux x86-64 versioned AppImage CDN path.
  url_pattern='^https://content-download-egs\.distro\.on\.epicgames\.com/Builds/EGLv2/[0-9]+\.[0-9]+\.[0-9]+(%2[Bb]|\+)g[0-9a-fA-F]+/Linux/EpicGamesLauncher-x86_64\.AppImage$'
  if [[ "$latest" =~ $url_pattern ]]; then
    current="$(cat "$stamp" 2>/dev/null || true)"
    if [[ "$force" == true || "$latest" != "$current" ]]; then
      echo "Downloading the latest Epic Games Launcher..." >&2
      if curl --disable --proto '=https' --fail --silent --show-error \
          --connect-timeout 15 --max-time 600 --max-filesize 1073741824 \
          --output "$tmp/launcher" "$latest" &&
          valid_image "$tmp/launcher"; then
        install_image "$latest"
      else
        echo "Epic update failed; keeping the existing AppImage." >&2
      fi
    fi
  else
    echo "Unexpected Epic download URL; keeping the existing AppImage." >&2
  fi
else
  echo "Could not check Epic for updates; using the existing AppImage." >&2
fi

rm -rf -- "$tmp"
trap - EXIT
flock -u 9
exec 9>&-
# appimage-run exports APPIMAGE as the path to our writable file, unlike
# wrapType2's immutable extracted store path.
exec "$EPIC_APPIMAGE_RUN" "$image" "$@"
