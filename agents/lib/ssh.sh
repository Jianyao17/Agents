# shellcheck shell=bash
# SSH access for an account.
#
# A public key is only meaningful inside the home directory of the account it
# belongs to, so the order is fixed: the account exists first, then the key.
#
#   sudo ./setup.sh create-user agent1
#   sudo ./setup.sh ssh-grant agent1 "ssh-ed25519 AAAA... laptop -> agent1"
#   sudo ./setup.sh ssh-grant agent1 /tmp/agent1.pub
#
# Every key installed here is recorded in $STATE_DIR/keys/<name>, so
# `ssh-revoke` and `remove` take back exactly those keys and never touch one
# that was put there by hand.

register "ssh-grant <name> [key]"  "install a public key for an account"
register "ssh-revoke <name> [key]" "remove keys this repo installed"
register "ssh-status [name]"           "check ownership, modes, installed keys"

# ---------------------------------------------------------------------------
# Bookkeeping: which keys did this repo install?
# ---------------------------------------------------------------------------

keys_file() { printf '%s/keys/%s' "$STATE_DIR" "$1"; }

# A key is identified by its base64 blob: stable when the comment changes, and
# the only part sshd compares.
key_blob() { awk 'NF >= 2 { print $2; exit }'; }

managed_count() {
  local f
  f="$(keys_file "$1")"
  if [ -f "$f" ]; then awk 'NF { n++ } END { print n + 0 }' "$f"; else printf '0\n'; fi
}

forget_repo_keys() {
  local f
  f="$(keys_file "$1")"
  [ -f "$f" ] || return 0
  run rm -f "$f"
}

# ---------------------------------------------------------------------------
# Reading keys
# ---------------------------------------------------------------------------

# True when the argument is a public key line rather than a path.
looks_like_key() {
  printf '%s\n' "$1" | awk 'NF && $1 ~ /^(ssh-|ecdsa-|sk-)/ { f = 1; exit } END { exit !f }'
}

# Read public keys and write them cleaned, one per line, into $2.
#
# Three sources, in the order they are checked:
#   /path/to/key.pub   a file
#   "ssh-ed25519 ..."  the key line itself, for pasting
#   "-" or nothing     standard input; on a terminal that means "paste, Ctrl-D"
#
# CRLF, blank lines and #comments are dropped. Dying on an empty result is
# deliberate: "granted nothing" is never what someone meant to do.
collect_keys() {
  local src="$1" out="$2" raw label
  label="${src:-stdin}"
  [ "$label" = "-" ] && label="stdin"

  raw="$(mktemp)"

  if [ -n "$src" ] && [ "$src" != "-" ] && [ -f "$src" ]; then
    [ -r "$src" ] || { rm -f "$raw"; die "cannot read key file: $src"; }
    cat -- "$src" >"$raw"
  elif [ -n "$src" ] && [ "$src" != "-" ] && looks_like_key "$src"; then
    # Not a file but shaped like a key: treat the argument as the key line.
    printf '%s\n' "$src" >"$raw"
    label="the key you pasted"
  elif [ -n "$src" ] && [ "$src" != "-" ]; then
    rm -f "$raw"
    die "not a file and not a public key: $src
A public key line starts with ssh-ed25519, ssh-rsa, ecdsa-sha2- or sk-.
If you pasted one, it must be quoted: ssh-grant $NAME \"ssh-ed25519 AAAA...\""
  else
    if [ -t 0 ]; then
      [ "$src" = "-" ] ||
        die "No key given. Pass a key, a file, or: $SELF ssh-grant $NAME -"
      printf 'Paste the public key, then press Ctrl-D:\n' >&2
    fi
    cat >"$raw"
  fi

  tr -d '\r' <"$raw" | awk '
    /^[[:space:]]*$/ { next }
    /^[[:space:]]*#/ { next }
    { sub(/^[[:space:]]+/, ""); sub(/[[:space:]]+$/, "") }
    NF < 2 { next }
    $1 !~ /^(ssh-|ecdsa-|sk-)/ { next }
    { print }
  ' >"$out"
  rm -f "$raw"

  [ -s "$out" ] || die "no public key found in $label"
}

# Rewrite $2 without the blobs listed in $3, keeping the owner and mode sshd
# insists on. Used by ssh-revoke and by remove.
drop_keys_from_file() {
  local u="$1" ak="$2" blobs="$3" gid tmp
  gid="$(gid_of "$u")"
  tmp="$(mktemp)"
  awk -v dropfile="$blobs" '
    BEGIN { while ((getline b < dropfile) > 0) if (b != "") drop[b] = 1 }
    /^[[:space:]]*(#|$)/ { print; next }
    NF >= 2 && ($2 in drop) { next }
    { print }
  ' "$ak" >"$tmp"
  run install -m 600 -o "$u" -g "$gid" "$tmp" "$ak"
  rm -f "$tmp"
}

# Called by `remove`: give up every key this repo installed for an account.
# Safe when the account or its home is already gone: it only acts on what the
# state file records.
revoke_managed_keys() {
  local u="$1" h ak blobs
  [ -s "$(keys_file "$u")" ] || return 0

  h="$(home_of "$u")"
  ak="${h:-/nonexistent}/.ssh/authorized_keys"
  if [ -f "$ak" ]; then
    blobs="$(mktemp)"
    cp "$(keys_file "$u")" "$blobs"
    drop_keys_from_file "$u" "$ak" "$blobs"
    rm -f "$blobs"
  fi
  forget_repo_keys "$u"
}

# ---------------------------------------------------------------------------
# Commands
# ---------------------------------------------------------------------------

help_ssh_grant() {
  cat <<EOF
$SELF ssh-grant <name> [key]

Copy one or more public keys into ~<name>/.ssh/authorized_keys with the owner
and mode sshd requires: 700 on ~<name>/.ssh, 600 on the file, both owned by the
account. Keys that are already there are skipped, so re-running is harmless.

  key   a file with public keys                /tmp/agent1.pub
        the key line itself (quoted!)          "ssh-ed25519 AAAA... laptop"
        "-" or omitted reads standard input    paste, then Ctrl-D

The account must exist first: authorized_keys lives inside its home.

  sudo $SELF create-user agent1

  # paste the whole line from ~/.ssh/agent1.pub, between the quotes
  sudo $SELF ssh-grant agent1 "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAA... laptop -> agent1"

  # or hand over the file, or paste and press Ctrl-D
  sudo $SELF ssh-grant agent1 /tmp/agent1.pub
  sudo $SELF ssh-grant agent1 -

  sudo $SELF ssh-status agent1
EOF
}

cmd_ssh_grant() {
  require_agent_user
  require_root

  local src="${ARGS[1]-}" h gid ak state tmp merged stmp line blob added=0 skipped=0

  step "SSH access for $NAME"

  # No key given and nothing piped in: in dry-run that is a plan, not an error.
  if [ "$DRY" -eq 1 ] && { [ -z "$src" ] || [ "$src" = "-" ]; } && [ -t 0 ]; then
    info "would install keys from stdin into $(home_of "$NAME")/.ssh/authorized_keys"
    return 0
  fi

  h="$(home_of "$NAME")"
  [ -n "$h" ] || die "cannot resolve the home directory of $NAME"
  [ -d "$h" ] || die "home $h does not exist for $NAME; re-run: sudo $SELF create-user $NAME"
  gid="$(gid_of "$NAME")"
  ak="$h/.ssh/authorized_keys"
  state="$(keys_file "$NAME")"

  tmp="$(mktemp)"
  merged="$tmp.merged"
  collect_keys "$src" "$tmp"

  # Count what is actually new, so the output says something useful.
  while IFS= read -r line; do
    blob="$(printf '%s\n' "$line" | key_blob)"
    if [ -f "$ak" ] && awk -v b="$blob" 'NF >= 2 && $2 == b { hit = 1 } END { exit !hit }' "$ak"; then
      skipped=$((skipped + 1))
    else
      added=$((added + 1))
    fi
  done <"$tmp"

  run install -d -m 700 -o "$NAME" -g "$gid" "$h/.ssh"

  if [ "$DRY" -eq 0 ]; then
    # Keep what is there, add what is new, drop duplicates by blob. Comments in
    # an existing file survive untouched.
    {
      [ -f "$ak" ] && cat "$ak"
      cat "$tmp"
    } | awk '
      /^[[:space:]]*(#|$)/ { print; next }
      NF >= 2 { if ($2 in seen) next; seen[$2] = 1; print }
    ' >"$merged"
  fi

  run install -m 600 -o "$NAME" -g "$gid" "$merged" "$ak"

  if [ "$DRY" -eq 1 ]; then
    info "would record the key(s) in $state"
  else
    mkdir -p "$STATE_DIR/keys" 2>/dev/null || true
    # Write to a temporary file first: redirecting to $state would truncate it
    # before it has been read back.
    stmp="$(mktemp)"
    {
      [ -f "$state" ] && cat "$state"
      awk 'NF >= 2 { print $2 }' "$tmp"
    } | awk 'NF && !seen[$1]++' | sort -u >"$stmp"
    mv -f "$stmp" "$state"
  fi

  rm -f "$tmp" "$merged"

  ok "$added new key(s), $skipped already present"
  kv "file" "$ak"
  if [ "$DRY" -eq 1 ]; then
    kv "managed" "$(managed_count "$NAME") now, $added to add"
  else
    kv "managed" "$(managed_count "$NAME") key(s) by this repo"
  fi
  say ""
  info "test from the laptop: ssh -i ~/.ssh/<key> $NAME@<host>"
  info "check it here:        sudo $SELF ssh-status $NAME"
}

help_ssh_revoke() {
  cat <<EOF
$SELF ssh-revoke <name> [key]

Remove keys from ~<name>/.ssh/authorized_keys.

  no key       every key this repo installed for the account
  key          a key file, or the key line itself (quoted)
  "-"          read the keys from standard input

Keys added by hand are never touched, because they were never recorded.
`remove` calls this automatically, so an account that is stopped or deleted
also loses the access this repo granted it.

  sudo $SELF ssh-revoke agent1
  sudo $SELF ssh-revoke agent1 /tmp/old.pub
  sudo $SELF ssh-revoke agent1 "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAA... old laptop"
EOF
}

cmd_ssh_revoke() {
  require_agent_user
  require_root

  local src="${ARGS[1]-}" h ak state blobs keep keys

  step "SSH access for $NAME"

  h="$(home_of "$NAME")"
  [ -n "$h" ] || die "cannot resolve the home directory of $NAME"
  ak="$h/.ssh/authorized_keys"
  state="$(keys_file "$NAME")"

  if [ -z "$src" ]; then
    if [ ! -s "$state" ]; then
      warn "this repo installed no keys for $NAME; pass a keyfile to remove a specific key"
      return 0
    fi
    blobs="$(mktemp)"
    cp "$state" "$blobs"
  else
    keys="$(mktemp)"
    collect_keys "$src" "$keys"
    blobs="$(mktemp)"
    awk 'NF >= 2 { print $2 }' "$keys" >"$blobs"
    rm -f "$keys"
  fi

  if [ ! -f "$ak" ]; then
    warn "$ak does not exist"
    forget_repo_keys "$NAME"
    rm -f "$blobs"
    return 0
  fi

  drop_keys_from_file "$NAME" "$ak" "$blobs"

  # Forget the keys we just removed, and only those.
  if [ -f "$state" ] && [ "$DRY" -eq 0 ]; then
    keep="$(mktemp)"
    awk -v dropfile="$blobs" '
      BEGIN { while ((getline b < dropfile) > 0) if (b != "") drop[b] = 1 }
      !($0 in drop)
    ' "$state" >"$keep"
    if [ -s "$keep" ]; then
      mv -f "$keep" "$state"
    else
      rm -f "$keep"
      forget_repo_keys "$NAME"
    fi
  fi

  rm -f "$blobs"
  ok "keys removed from $ak"
  info "inspect: sudo $SELF ssh-status $NAME"
}

help_ssh_status() {
  cat <<EOF
$SELF ssh-status [name]

Without a name, every account in the registry is checked. For each one this
prints the home directory and the state of authorized_keys: owner, mode, how
many keys are installed, and how many came from this repo.

It also reports the sshd unit, and how many VS Code server versions sit in
~/.vscode-server/bin. That directory grows by one copy per VS Code update and
is the only thing on the server side of Remote - SSH that needs cleaning up.

  sudo $SELF ssh-status
  sudo $SELF ssh-status agent1
EOF
}

sshd_state() {
  local s b
  s=""
  if command -v systemctl >/dev/null 2>&1; then
    s="$(systemctl is-active ssh 2>/dev/null || true)"
    if [ "$s" != "active" ]; then s="$(systemctl is-active sshd 2>/dev/null || true)"; fi
  fi
  [ -n "$s" ] && [ "$s" != "unknown" ] || s="unknown"
  b="$(command -v sshd 2>/dev/null || printf 'not found')"
  printf '%s (%s)' "$s" "$b"
}

cmd_ssh_status() {
  local -a names=()
  if [ -n "${ARGS[0]-}" ]; then
    names=("${ARGS[0]}")
  else
    mapfile -t names < <(registry_list)
  fi

  step "SSH"
  kv "sshd" "$(sshd_state)"

  if [ "${#names[@]}" -eq 0 ]; then
    warn "no agents yet — run: sudo $SELF provision <name>"
    return 0
  fi

  local n h ak mode count managed vs
  for n in "${names[@]}"; do
    printf '\n   %s%s%s\n' "$C_CYAN" "$n" "$C_RESET"
    if ! exists "$n"; then
      warn "user does not exist (stale registry entry?)"
      continue
    fi

    h="$(home_of "$n")"
    ak="$h/.ssh/authorized_keys"

    if [ "$(id -u)" -ne 0 ]; then
      kv "home" "$h"
      kv "keys" "run with sudo to inspect"
      continue
    fi

    mode="$(stat -c '%a' "$h" 2>/dev/null || echo '?')"
    kv "home" "$h ($mode)"
    if [ "$mode" != "?" ]; then
      # Group/other write bit on the home makes sshd ignore authorized_keys.
      if [ $(( (8#$mode / 8) % 8 & 2 )) -ne 0 ] || [ $(( 8#$mode % 8 & 2 )) -ne 0 ]; then
        warn "home is writable by group/other; sshd StrictModes will refuse the key"
      fi
    fi

    if [ ! -f "$ak" ]; then
      kv "keys" "none ($ak missing)"
    else
      count="$(awk '$1 !~ /^#/ && NF >= 2 { n++ } END { print n + 0 }' "$ak")"
      managed="$(managed_count "$n")"
      kv "keys" "$count installed, $managed from this repo"
      kv "file" "$(stat -c '%U:%G %a' "$ak" 2>/dev/null || echo '?')"
      [ "$(stat -c '%U' "$ak" 2>/dev/null || echo '?')" = "$n" ] ||
        warn "authorized_keys is not owned by $n; sshd will refuse it"
      mode="$(stat -c '%a' "$ak" 2>/dev/null || echo '?')"
      case "$mode" in
        600|400) ;;
        '?') ;;
        *) warn "authorized_keys mode is $mode; 600 is what sshd expects" ;;
      esac
    fi

    vs="$h/.vscode-server/bin"
    if [ -d "$vs" ]; then
      kv "vscode-server" "$(find "$vs" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | wc -l) version dir(s), $(du -sh "$vs" 2>/dev/null | cut -f1)"
    else
      kv "vscode-server" "none yet (appears on the first Remote - SSH connect)"
    fi
  done
}
