# shellcheck shell=bash
# Small TUI helpers: boxes, key-driven menus, prompts, and loading bars.
# Pure Bash + coreutils; no ncurses, dialog, or whiptail.

ui_repeat() {
  local ch="$1" n="$2" out=""
  while [ "$n" -gt 0 ]; do
    out+="$ch"
    n=$((n - 1))
  done
  printf '%s' "$out"
}

ui_term_width() {
  local cols=""
  if [ -t 1 ] && command -v stty >/dev/null 2>&1; then
    cols="$(stty size 2>/dev/null | awk '{print $2}')"
  fi
  [ -n "$cols" ] || cols="${COLUMNS:-80}"
  case "$cols" in
    ''|*[!0-9]*) cols=80 ;;
  esac
  [ "$cols" -gt 76 ] && cols=76
  [ "$cols" -lt 20 ] && cols=20
  printf '%s' "$cols"
}

ui_term_rows() {
  local rows=""
  if [ -t 1 ] && command -v stty >/dev/null 2>&1; then
    rows="$(stty size 2>/dev/null | awk '{print $1}')"
  fi
  [ -n "$rows" ] || rows="${LINES:-24}"
  case "$rows" in
    ''|*[!0-9]*) rows=24 ;;
  esac
  [ "$rows" -lt 10 ] && rows=10
  printf '%s' "$rows"
}

ui_init() {
  UI_W="$(ui_term_width)"
  UI_ROWS="$(ui_term_rows)"
  UI_SCREEN=0
  UI_POINTER=">"
  if [ "$UI_ROWS" -ge 26 ]; then
    UI_LAYOUT="full"
  elif [ "$UI_ROWS" -ge 23 ]; then
    UI_LAYOUT="compact"
  else
    UI_LAYOUT="minimal"
  fi
  if [ "$IS_UTF8" -eq 1 ]; then
    UI_TL="┌"
    UI_TR="┐"
    UI_BL="└"
    UI_BR="┘"
    UI_H="─"
    UI_V="│"
    UI_ML="├"
    UI_MR="┤"
  else
    UI_TL="+"
    UI_TR="+"
    UI_BL="+"
    UI_BR="+"
    UI_H="-"
    UI_V="|"
    UI_ML="+"
    UI_MR="+"
  fi
  if [ "$USE_COLOR" -eq 1 ]; then
    UI_BORDER="$C_DIM"
    UI_SELECT="$C_REVERSE$C_BOLD"
  else
    UI_BORDER=""
    UI_SELECT=""
  fi
}

# Alternate screen: the menu never pollutes or scrolls normal scrollback.
ui_screen_enter() {
  [ "$IS_TTY" -eq 1 ] || return 0
  [ "${UI_SCREEN:-0}" -eq 1 ] && return 0
  UI_SCREEN=1
  printf '\033[?1049h\033[H\033[2J'
}

ui_screen_leave() {
  [ "$IS_TTY" -eq 1 ] || return 0
  [ "${UI_SCREEN:-0}" -eq 1 ] || return 0
  UI_SCREEN=0
  printf '\033[?1049l'
}

ui_screen_home() {
  printf '\033[H'
}

ui_screen_clear_below() {
  printf '\033[J'
}

ui_cursor_hide() {
  [ "$IS_TTY" -eq 1 ] && printf '\033[?25l'
  return 0
}

ui_cursor_show() {
  [ "$IS_TTY" -eq 1 ] && printf '\033[?25h'
  return 0
}

ui_cursor_to() {
  local row="$1"
  printf '\033[%d;1H' "$row"
}

ui_hint() {
  local text="$1" max=$((UI_W - 2))
  [ "$max" -ge 0 ] || max=0
  if [ "${#text}" -gt "$max" ]; then
    text="${text:0:max}"
  fi
  printf '  %s%s%s\n' "$C_DIM" "$text" "$C_RESET"
}

ui_box_top() {
  printf '%s%s%s%s%s%s\n' \
    "$UI_BORDER" "$UI_TL" "$(ui_repeat "$UI_H" $((UI_W - 2)))" "$UI_TR" "$C_RESET" ""
}

ui_box_sep() {
  printf '%s%s%s%s%s%s\n' \
    "$UI_BORDER" "$UI_ML" "$(ui_repeat "$UI_H" $((UI_W - 2)))" "$UI_MR" "$C_RESET" ""
}

ui_box_bottom() {
  printf '%s%s%s%s%s%s\n' \
    "$UI_BORDER" "$UI_BL" "$(ui_repeat "$UI_H" $((UI_W - 2)))" "$UI_BR" "$C_RESET" ""
}

# Color fills the whole inner width, so reverse video highlights a full row.
ui_box_line() {
  local content="$1" color="${2:-}"
  local max=$((UI_W - 4))
  [ "$max" -ge 0 ] || max=0
  if [ "${#content}" -gt "$max" ]; then
    content="${content:0:max}"
  fi
  local pad=$((max - ${#content}))
  printf '%s%s%s %s%s%*s%s %s%s%s\n' \
    "$UI_BORDER" "$UI_V" "$C_RESET" \
    "$color" "$content" "$pad" "" "$C_RESET" \
    "$UI_BORDER" "$UI_V" "$C_RESET"
}

_ui_loading_frame() {
  local label="$1" tick="$2"
  local cols="" bar=18 label_max fill empty
  if command -v stty >/dev/null 2>&1; then
    cols="$(stty size <&2 2>/dev/null | awk '{print $2}')"
  fi
  case "$cols" in
    ''|*[!0-9]*) cols=80 ;;
  esac
  [ "$cols" -lt 20 ] && cols=20
  [ "$cols" -lt 60 ] && bar=10
  label_max=$((cols - bar - 5))
  [ "$label_max" -lt 4 ] && label_max=4
  label="${label:0:label_max}"
  fill=$((tick % (bar + 1)))
  empty=$((bar - fill))
  printf '\r%s%s%s [%s%s%s%s%s%s%s] ' \
    "$C_DIM" "$label" "$C_RESET" \
    "$C_CYAN" "$(ui_repeat '#' "$fill")" "$C_RESET" \
    "$C_DIM" "$(ui_repeat '.' "$empty")" "$C_RESET" >&2
}

with_loading() {
  local label="$1"
  shift
  if [ "$JSON_OUTPUT" -eq 1 ] || [ ! -t 2 ] || [ "${TERM:-dumb}" = "dumb" ]; then
    "$@"
    return
  fi

  local tmp status pid rc tick=0
  tmp="$(mktemp "${TMPDIR:-/tmp}/orca-load.XXXXXX")"
  status="$tmp.status"
  ( "$@" >"$tmp" 2>/dev/null; printf '%s' "$?" >"$status" ) &
  pid=$!

  while [ ! -s "$status" ]; do
    _ui_loading_frame "$label" "$tick"
    tick=$((tick + 1))
    sleep 0.1
  done

  wait "$pid" 2>/dev/null || true
  rc="$(cat "$status")"
  printf '\r\033[K' >&2
  cat "$tmp"
  rm -f "$tmp" "$status"
  return "$rc"
}

ui_pause() {
  local key seq
  ui_cursor_show
  printf '\n%sEnter: menu  Esc: exit%s ' "$C_DIM" "$C_RESET"
  if IFS= read -rsn1 key; then
    if [ "$key" = $'\x1b' ]; then
      read -rsn2 -t 0.05 seq || seq=""
      if [ -z "$seq" ]; then
        UI_EXIT=1
      fi
    fi
  else
    UI_EXIT=1
  fi
  printf '\n'
}

ui_prompt() {
  local label="$1" value=""
  ui_cursor_show
  ui_screen_home
  printf '\033[2J'
  printf '%s%s%s ' "$C_BOLD" "$label" "$C_RESET"
  IFS= read -r value || value=""
  printf '\n'
  ui_cursor_hide
  UI_INPUT="$value"
}

ui_choose() {
  local title="$1"
  shift
  local -a items=("$@")
  local n=${#items[@]} idx=0 key seq i pointer content

  UI_CHOICE=-1
  [ "$n" -gt 0 ] || return 0

  while true; do
    ui_screen_home
    ui_box_top
    ui_box_line "  $title" "$C_BOLD$C_CYAN"
    ui_box_sep
    for ((i = 0; i < n; i++)); do
      pointer=" "
      [ "$i" -eq "$idx" ] && pointer="$UI_POINTER"
      content="$(printf '  %s %d  %s' "$pointer" "$((i + 1))" "${items[$i]}")"
      if [ "$i" -eq "$idx" ]; then
        ui_box_line "$content" "$UI_SELECT"
      else
        ui_box_line "$content"
      fi
    done
    ui_box_line "    0  Back" "$C_DIM"
    ui_box_bottom
    if [ "$UI_W" -ge 60 ]; then
      ui_hint "up/down move - Enter select - 1-9 shortcut - 0 back"
    else
      ui_hint "arrows move - Enter select - 0 back"
    fi
    ui_screen_clear_below

    if IFS= read -rsn1 key; then :; else break; fi
    case "$key" in
      $'\x1b')
        read -rsn2 -t 0.05 seq || seq=""
        case "$seq" in
          '[A') if [ "$idx" -gt 0 ]; then idx=$((idx - 1)); else idx=$((n - 1)); fi ;;
          '[B') if [ "$idx" -lt $((n - 1)) ]; then idx=$((idx + 1)); else idx=0; fi ;;
          '') UI_EXIT=1; UI_CHOICE=-1; break ;;
        esac
        ;;
      ''|$'\n') UI_CHOICE=$idx; break ;;
      [1-9])
        i=$((key - 1))
        if [ "$i" -lt "$n" ]; then
          UI_CHOICE=$i
          break
        fi
        ;;
      k) if [ "$idx" -gt 0 ]; then idx=$((idx - 1)); else idx=$((n - 1)); fi ;;
      j) if [ "$idx" -lt $((n - 1)) ]; then idx=$((idx + 1)); else idx=0; fi ;;
      0|q|Q) UI_CHOICE=-1; break ;;
    esac
  done
}

ui_main_latest_line() {
  local loading="$1" latest="$2" tick="$3"
  local width=14 fill empty display
  [ "$UI_LAYOUT" = "compact" ] && width=12
  if [ "$loading" -eq 1 ]; then
    fill=$((tick % 17))
    empty=$((16 - fill))
    display="$(printf '  %-*s checking [%s%s]' "$width" 'Latest' \
      "$(ui_repeat '#' "$fill")" "$(ui_repeat '.' "$empty")")"
    ui_box_line "$display" "$C_DIM"
  else
    ui_box_line "$(printf '  %-*s %s' "$width" 'Latest' "$latest")"
  fi
}

ui_main_render() {
  local installed="$1" service="$2" timer="$3" mode="$4" address="$5"
  local idx="$6" loading="$7" latest="$8" tick="$9"
  local row=0 i pointer content color display fill empty

  UI_M_INSTALLED="$installed"
  UI_M_SERVICE="$service"
  UI_M_TIMER="$timer"
  UI_M_MODE="$mode"
  UI_M_ADDRESS="$address"

  ui_screen_home
  ui_box_top
  row=1

  case "$UI_LAYOUT" in
    full)
      ui_box_line "  ORCA HEADLESS" "$C_BOLD$C_CYAN"; row=$((row + 1))
      ui_box_line "  $(uname -s) / $(uname -m) / user $USER" "$C_DIM"; row=$((row + 1))
      ui_box_sep; row=$((row + 1))
      ui_box_line "  Status" "$C_BOLD"; row=$((row + 1))
      ui_box_line "$(printf '  %-14s %s' 'Installed' "$installed")"; row=$((row + 1))
      if [ "$service" = "active" ]; then color="$C_GREEN"; else color="$C_RED"; fi
      ui_box_line "$(printf '  %-14s %s' 'Service' "$service")" "$color"; row=$((row + 1))
      ui_box_line "$(printf '  %-14s %s' 'Network' "$mode / ${address:-none}")"; row=$((row + 1))
      if [ "$timer" = "active" ]; then color="$C_GREEN"; else color="$C_DIM"; fi
      ui_box_line "$(printf '  %-14s %s' 'Auto-update' "$timer")" "$color"; row=$((row + 1))
      ui_main_latest_line "$loading" "$latest" "$tick"; row=$((row + 1)); UI_LATEST_ROW=$row
      ui_box_sep; row=$((row + 1))
      ui_box_line "  Actions" "$C_BOLD"; row=$((row + 1))
      ;;
    compact)
      ui_box_line "  ORCA HEADLESS  $(uname -s)/$(uname -m)" "$C_BOLD$C_CYAN"; row=$((row + 1))
      ui_box_sep; row=$((row + 1))
      ui_box_line "$(printf '  %-12s %s' 'Installed' "$installed")"; row=$((row + 1))
      if [ "$service" = "active" ]; then color="$C_GREEN"; else color="$C_RED"; fi
      ui_box_line "$(printf '  %-12s %s  (auto-update %s)' 'Service' "$service" "$timer")" "$color"
      row=$((row + 1))
      ui_box_line "$(printf '  %-12s %s' 'Network' "$mode / ${address:-none}")"; row=$((row + 1))
      ui_main_latest_line "$loading" "$latest" "$tick"; row=$((row + 1)); UI_LATEST_ROW=$row
      ui_box_sep; row=$((row + 1))
      ui_box_line "  Actions" "$C_BOLD"; row=$((row + 1))
      ;;
    *)
      ui_box_line "  ORCA HEADLESS" "$C_BOLD$C_CYAN"; row=$((row + 1))
      ui_box_line "$(printf '  %s  |  %s  |  %s' "$installed" "$service" "$mode")"
      row=$((row + 1))
      if [ "$loading" -eq 1 ]; then
        display="checking [$(ui_repeat '#' $((tick % 9)))$(ui_repeat '.' $((8 - tick % 9)))]"
      else
        display="$latest"
      fi
      ui_box_line "$(printf '  latest %s' "$display")" "$C_DIM"; row=$((row + 1)); UI_LATEST_ROW=$row
      ;;
  esac

  local -a labels=(
    "Install / reinstall"
    "Update"
    "Auto-update"
    "Status"
    "Doctor"
    "Network"
    "Pair device"
    "Backup / restore"
    "Logs"
    "Uninstall"
    "Exit"
  )
  local -a keys=("1" "2" "3" "4" "5" "6" "7" "8" "9" "u" "0")
  local n=${#labels[@]}
  for ((i = 0; i < n; i++)); do
    pointer=" "
    [ "$i" -eq "$idx" ] && pointer="$UI_POINTER"
    content="$(printf '  %s %s  %s' "$pointer" "${keys[$i]}" "${labels[$i]}")"
    if [ "$i" -eq "$idx" ]; then
      ui_box_line "$content" "$UI_SELECT"
    else
      ui_box_line "$content"
    fi
    row=$((row + 1))
  done
  ui_box_bottom; row=$((row + 1))
  if [ "$UI_ROWS" -ge 18 ]; then
    if [ "$UI_W" -ge 72 ]; then
      ui_hint "up/down move - Enter select - 1-9 shortcut - u uninstall - 0 quit"
    elif [ "$UI_W" -ge 48 ]; then
      ui_hint "arrows move - Enter select - 0 quit"
    else
      ui_hint "Enter select - 0 quit"
    fi
  fi
  ui_screen_clear_below
}

ui_main_paint_latest() {
  local loading="$1" latest="$2" tick="$3"
  local display fill empty
  ui_cursor_to "$UI_LATEST_ROW"
  case "$UI_LAYOUT" in
    full|compact)
      ui_main_latest_line "$loading" "$latest" "$tick"
      ;;
    *)
      if [ "$loading" -eq 1 ]; then
        display="checking [$(ui_repeat '#' $((tick % 9)))$(ui_repeat '.' $((8 - tick % 9)))]"
      else
        display="$latest"
      fi
      ui_box_line "$(printf '  latest %s' "$display")" "$C_DIM"
      ;;
  esac
}

ui_main_menu() {
  local installed="$1" service="$2" timer="$3" mode="$4" address="$5"
  local -a labels=(
    "Install / reinstall"
    "Update"
    "Auto-update"
    "Status"
    "Doctor"
    "Network"
    "Pair device"
    "Backup / restore"
    "Logs"
    "Uninstall"
    "Exit"
  )
  local -a keys=("1" "2" "3" "4" "5" "6" "7" "8" "9" "u" "0")
  local n=${#labels[@]} idx=0 key seq i
  local tmp status_file pid="" latest="" tick=0 loading=1 refresh=0

  tmp="$(mktemp "${TMPDIR:-/tmp}/orca-latest.XXXXXX")"
  status_file="$tmp.status"
  ( latest_version >"$tmp" 2>/dev/null; printf '%s' "$?" >"$status_file" ) &
  pid=$!
  MENU_CHOICE=-1

  ui_main_render "$installed" "$service" "$timer" "$mode" "$address" \
    "$idx" "$loading" "$latest" "$tick"

  while true; do
    if [ -n "$pid" ] && [ -s "$status_file" ]; then
      wait "$pid" 2>/dev/null || true
      pid=""
      if [ "$(cat "$status_file")" = "0" ]; then
        latest="$(cat "$tmp")"
      else
        latest=""
      fi
      [ -n "$latest" ] || latest="unavailable"
      loading=0
      ui_main_render "$installed" "$service" "$timer" "$mode" "$address" \
        "$idx" "$loading" "$latest" "$tick"
    fi

    refresh=0
    if [ "$loading" -eq 1 ]; then
      if IFS= read -rsn1 -t 0.2 key; then :; else
        tick=$((tick + 1))
        ui_main_paint_latest "$loading" "$latest" "$tick"
        continue
      fi
    else
      if IFS= read -rsn1 key; then :; else break; fi
    fi

    case "$key" in
      $'\x1b')
        read -rsn2 -t 0.05 seq || seq=""
        case "$seq" in
          '[A') if [ "$idx" -gt 0 ]; then idx=$((idx - 1)); else idx=$((n - 1)); fi; refresh=1 ;;
          '[B') if [ "$idx" -lt $((n - 1)) ]; then idx=$((idx + 1)); else idx=0; fi; refresh=1 ;;
          '') UI_EXIT=1; MENU_CHOICE=10; break ;;
        esac
        ;;
      ''|$'\n') MENU_CHOICE=$idx; break ;;
      [1-9])
        i=$((key - 1))
        if [ "$i" -lt 9 ]; then
          MENU_CHOICE=$i
          break
        fi
        ;;
      u|U) MENU_CHOICE=9; break ;;
      0|q|Q) MENU_CHOICE=10; break ;;
      k) if [ "$idx" -gt 0 ]; then idx=$((idx - 1)); else idx=$((n - 1)); fi; refresh=1 ;;
      j) if [ "$idx" -lt $((n - 1)) ]; then idx=$((idx + 1)); else idx=0; fi; refresh=1 ;;
    esac

    if [ "$refresh" -eq 1 ]; then
      ui_main_render "$installed" "$service" "$timer" "$mode" "$address" \
        "$idx" "$loading" "$latest" "$tick"
    fi
  done

  if [ -n "$pid" ]; then
    kill "$pid" 2>/dev/null || true
    wait "$pid" 2>/dev/null || true
  fi
  rm -f "$tmp" "$status_file"
}
