# shellcheck shell=bash
# GitHub releases, downloads, checksums, and release switching.
# ---------------------------------------------------------------------------
# Version and release handling
# ---------------------------------------------------------------------------

asset_arch() {
  case "$ARCH_RAW" in
    x86_64|amd64) printf 'x64' ;;
    aarch64|arm64) printf 'arm64' ;;
    *) return 1 ;;
  esac
}

asset_name() {
  printf 'orca-server-linux-%s.tar.gz' "$(asset_arch)"
}

current_release_dir() {
  if [ -L "$OPT_DIR/current" ]; then
    readlink -f "$OPT_DIR/current" 2>/dev/null || true
  fi
}

installed_version() {
  local dir
  dir="$(current_release_dir)"
  if [ -n "$dir" ] && [ -d "$dir" ]; then
    basename -- "$dir"
    return 0
  fi
  return 1
}

orca_bin() {
  if [ -x "$OPT_DIR/current/bin/orca-ide" ]; then
    printf '%s' "$OPT_DIR/current/bin/orca-ide"
  elif [ -x "$BIN_DIR/orca-ide" ]; then
    printf '%s' "$BIN_DIR/orca-ide"
  else
    return 1
  fi
}

github_latest_version() {
  local body tag
  if command -v curl >/dev/null 2>&1; then
    body="$(curl -fsSL --connect-timeout 5 --max-time 15 \
      -H 'Accept: application/vnd.github+json' \
      https://api.github.com/repos/stablyai/orca/releases/latest 2>/dev/null || true)"
  elif command -v wget >/dev/null 2>&1; then
    body="$(wget -qO- --timeout=15 https://api.github.com/repos/stablyai/orca/releases/latest 2>/dev/null || true)"
  else
    return 1
  fi
  tag="$(printf '%s\n' "$body" | sed -n 's/.*"tag_name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)"
  if [ -z "$tag" ]; then
    # Fallback: resolve the /releases/latest redirect without the API.
    local url=""
    if command -v curl >/dev/null 2>&1; then
      url="$(curl -fsSIL -o /dev/null -w '%{url_effective}' --connect-timeout 5 --max-time 15 \
        https://github.com/stablyai/orca/releases/latest 2>/dev/null || true)"
    fi
    tag="${url##*/}"
  fi
  case "$tag" in
    ''|latest|releases|tag) return 1 ;;
  esac
  normalize_version "$tag"
}

latest_version() {
  if [ -n "$ORCA_PIN_VERSION" ]; then
    normalize_version "$ORCA_PIN_VERSION"
    return 0
  fi
  [ "$ORCA_CHANNEL" = "stable" ] || die "Only the stable channel is supported in this version."
  github_latest_version
}

download_file() {
  local url="$1" dest="$2"
  mkdir -p "$(dirname -- "$dest")"
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '%s[dry-run]%s download %s -> %s\n' "$C_DIM" "$C_RESET" "$url" "$dest"
    return 0
  fi
  if command -v curl >/dev/null 2>&1; then
    if ! curl -fL --retry 3 --retry-delay 2 --connect-timeout 15 --max-time 600 -o "$dest" "$url"; then
      rm -f "$dest"
      die "Download failed: $url"
    fi
  elif command -v wget >/dev/null 2>&1; then
    if ! wget -q --tries=3 --timeout=30 -O "$dest" "$url"; then
      rm -f "$dest"
      die "Download failed: $url"
    fi
  else
    die "curl or wget is required to download releases."
  fi
}

verify_checksum() {
  local file="$1" sums="$2" asset expected actual
  asset="$(basename -- "$file")"
  expected="$(awk -v f="$asset" '$2==f || $2=="*"f {print $1; exit}' "$sums" 2>/dev/null || true)"
  if [ -z "$expected" ]; then
    die "No checksum found for $asset in $(basename -- "$sums")."
  fi
  actual="$(sha256sum "$file" | awk '{print $1}')"
  if [ "$expected" != "$actual" ]; then
    rm -f "$file"
    die "Checksum mismatch for $asset (expected $expected, got $actual)."
  fi
  verbose "checksum ok: $asset"
}

install_release() {
  local version="$1"
  assert_safe_opt_dir
  valid_version "$version" || die "Invalid version: $version"
  local arch asset release_dir tar_file sums_file extract_dir src
  arch="$(asset_arch)" || die "Unsupported architecture: $ARCH_RAW"
  asset="$(asset_name)"
  release_dir="$OPT_DIR/releases/$version"
  tar_file="$OPT_DIR/downloads/$version/$asset"
  sums_file="$OPT_DIR/downloads/$version/orca-server-sha256sums.txt"

  if [ -x "$release_dir/bin/orca-ide" ]; then
    info "Release $version is already installed."
    return 0
  fi

  if [ "$DRY_RUN" -eq 1 ]; then
    info "Would download and install $asset for version $version."
    return 0
  fi

  mkdir -p "$OPT_DIR/releases" "$OPT_DIR/downloads/$version"
  chmod 700 "$OPT_DIR" "$OPT_DIR/downloads" "$OPT_DIR/downloads/$version" 2>/dev/null || true

  local base="https://github.com/stablyai/orca/releases/download/v$version"
  if [ ! -f "$tar_file" ]; then
    info "Downloading $asset $version..."
    download_file "$base/$asset" "$tar_file"
  else
    verbose "Using cached $tar_file"
  fi
  info "Downloading checksums..."
  download_file "$base/orca-server-sha256sums.txt" "$sums_file"
  verify_checksum "$tar_file" "$sums_file"

  info "Extracting Orca $version..."
  extract_dir="$(mktemp -d "$OPT_DIR/releases/.extract.XXXXXX")"
  tar -xzf "$tar_file" -C "$extract_dir"
  src=""
  if [ -d "$extract_dir/orca-server-$version-linux-$arch" ]; then
    src="$extract_dir/orca-server-$version-linux-$arch"
  else
    local count
    count="$(find "$extract_dir" -mindepth 1 -maxdepth 1 -type d | wc -l | tr -d ' ')"
    if [ "$count" = "1" ]; then
      src="$(find "$extract_dir" -mindepth 1 -maxdepth 1 -type d | head -n 1)"
    else
      src="$extract_dir"
    fi
  fi
  [ -x "$src/bin/orca-ide" ] || die "Downloaded archive does not contain bin/orca-ide."

  rm -rf "$release_dir"
  mv "$src" "$release_dir"
  rm -rf "$extract_dir"
  chmod 755 "$release_dir/bin/orca-ide" 2>/dev/null || true
  ok "Installed release files for $version."
}

switch_current() {
  local version="$1"
  local target="$OPT_DIR/releases/$version"
  [ -d "$target" ] || die "Release directory not found: $target"
  if [ "$DRY_RUN" -eq 0 ]; then
    mkdir -p "$OPT_DIR"
  fi
  if [ -e "$OPT_DIR/current" ] && [ ! -L "$OPT_DIR/current" ]; then
    warn "Existing current is not a symlink; moving it aside."
    run mv "$OPT_DIR/current" "$OPT_DIR/current.bak.$(date +%Y%m%d-%H%M%S)"
  fi
  if [ "$DRY_RUN" -eq 1 ]; then
    info "Would point $OPT_DIR/current to releases/$version."
    return 0
  fi
  rm -f "$OPT_DIR/.current.new.$$"
  ln -s "releases/$version" "$OPT_DIR/.current.new.$$"
  mv -Tf "$OPT_DIR/.current.new.$$" "$OPT_DIR/current"
  ok "Active release: $version"
}

list_releases() {
  [ -d "$OPT_DIR/releases" ] || return 0
  find "$OPT_DIR/releases" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' 2>/dev/null \
    | grep -E '^[0-9]+(\.[0-9]+){1,3}$' \
    | sort -V
}

previous_release() {
  local current="$1" releases prev=""
  releases="$(list_releases)"
  while IFS= read -r r; do
    [ -n "$r" ] || continue
    [ "$r" = "$current" ] && break
    prev="$r"
  done <<<"$releases"
  [ -n "$prev" ] && printf '%s' "$prev"
}

prune_releases() {
  local keep="${ORCA_KEEP_RELEASES:-3}" current releases count kept=0 r
  case "$keep" in ''|*[!0-9]*) keep=3 ;; esac
  [ "$keep" -ge 2 ] || keep=2
  current="$(installed_version 2>/dev/null || true)"
  releases="$(list_releases)"
  count="$(printf '%s\n' "$releases" | grep -c . || true)"
  if [ "$count" -le "$keep" ]; then
    return 0
  fi
  while IFS= read -r r; do
    [ -n "$r" ] || continue
    if [ "$r" = "$current" ]; then
      kept=$((kept + 1))
      continue
    fi
    if [ "$kept" -lt "$keep" ]; then
      kept=$((kept + 1))
      continue
    fi
    info "Removing old release $r"
    run rm -rf "$OPT_DIR/releases/$r"
    run rm -rf "$OPT_DIR/downloads/$r"
  done <<<"$(printf '%s\n' "$releases" | sort -Vr)"
}
