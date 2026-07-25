# zsh-bookmarks - lightweight bookmark manager for Zsh
# Copyright (c) 2026 HyperbolicSpaceApps OÜ
# MIT License — see LICENSE for details

BOOKMARKS_DIR="$HOME/.bookmarks"
GTK_BOOKMARKS="$HOME/.config/gtk-3.0/bookmarks"

[[ -d "$BOOKMARKS_DIR" ]] || mkdir -p "$BOOKMARKS_DIR"

# --- helpers ---------------------------------------------------------------

# True for any bookmark entry, including a dangling symlink.
# (-e follows the link and lies about broken ones; -L tests the link itself.)
_bm_exists() { [[ -L "$BOOKMARKS_DIR/$1" || -e "$BOOKMARKS_DIR/$1" ]] }

# Resolve a user-supplied path. Bookmark-relative forms like "work/sub" are
# expanded; absolute paths are left alone.
_bm_resolve() {
  local input="$1" bm_name rest bm_target
  if [[ "$input" != /* && "$input" == */* ]]; then
    bm_name="${input%%/*}"
    rest="${input#*/}"
    if [[ -n "$bm_name" ]] && _bm_exists "$bm_name"; then
      bm_target="$(readlink -f "$BOOKMARKS_DIR/$bm_name" 2>/dev/null)"
      [[ -n "$bm_target" ]] && input="$bm_target/$rest"
    fi
  fi
  # -m canonicalises without requiring existence; the caller validates.
  readlink -m -- "$input" 2>/dev/null || print -r -- "${input%/}"
}

_bm_gtk_add() {
  [[ -f "$GTK_BOOKMARKS" ]] || return 0
  print -r -- "file://$2 $1" >> "$GTK_BOOKMARKS"
}

_bm_gtk_del() {
  [[ -f "$GTK_BOOKMARKS" ]] || return 0
  local esc="${1//\//\\/}"
  sed -i "/ ${esc}\$/d" "$GTK_BOOKMARKS"
}

# --- main ------------------------------------------------------------------

bm() {
  local usage='Usage:
  bm [option|name]

Options:
  <enter>            list bookmark names
  <tab>              bookmark name autocomplete
  <name>             cd to bookmark
  -n <name> <path>   new bookmark
  -m <old> <new>     move bookmark
  -r <name>          remove bookmark
  -a                 all bookmarks as list (name → destination)
  -h                 show this help
'

  case "$1" in
    "")   ls "$BOOKMARKS_DIR" ;;

    -a)   # detailed list; plain readlink so broken links still show a target
          local link target
          for link in "$BOOKMARKS_DIR"/*(N@); do
            target="$(readlink -f "$link" 2>/dev/null)"
            if [[ -n "$target" ]]; then
              printf "%s -> %s\n" "${link##*/}" "$target"
            else
              printf "%s -> %s  [broken]\n" "${link##*/}" "$(readlink "$link")"
            fi
          done ;;

    -n)   if [[ -z "$2" || -z "$3" ]]; then
            print -u2 "Usage: bm -n <name> <path>"
            return 2
          elif [[ "$2" == */* || "$2" == -* ]]; then
            print -u2 "Invalid bookmark name: '$2'"
            return 2
          elif _bm_exists "$2"; then
            print -u2 "Bookmark '$2' already exists -> $(readlink "$BOOKMARKS_DIR/$2")"
            print -u2 "Remove it first with: bm -r $2"
            return 1
          else
            local target
            target="$(_bm_resolve "$3")"
            if [[ ! -d "$target" ]]; then
              print -u2 "Not a directory: $target"
              return 1
            fi
            ln -s "$target" "$BOOKMARKS_DIR/$2" || return 1
            _bm_gtk_add "$2" "$target"
            hash -d "$2"="$target"
            print -r -- "Bookmark '$2' -> $target"
          fi ;;

    -m)   if [[ -z "$2" || -z "$3" ]]; then
            print -u2 "Usage: bm -m <old> <new>"
            return 2
          elif [[ "$3" == */* || "$3" == -* ]]; then
            print -u2 "Invalid bookmark name: '$3'"
            return 2
          elif ! _bm_exists "$2"; then
            print -u2 "No bookmark named '$2'"
            return 1
          elif _bm_exists "$3"; then
            print -u2 "Bookmark '$3' already exists"
            return 1
          else
            local target
            target="$(readlink "$BOOKMARKS_DIR/$2")"
            mv "$BOOKMARKS_DIR/$2" "$BOOKMARKS_DIR/$3" || return 1
            _bm_gtk_del "$2"
            _bm_gtk_add "$3" "$target"
            unhash -d "$2" 2>/dev/null
            hash -d "$3"="$target"
            print -r -- "Renamed '$2' -> '$3'  ($target)"
          fi ;;

    -r)   if [[ -z "$2" ]]; then
            print -u2 "Usage: bm -r <name>"
            return 2
          elif ! _bm_exists "$2"; then
            print -u2 "No bookmark named '$2'"
            return 1
          else
            rm "$BOOKMARKS_DIR/$2" || return 1
            _bm_gtk_del "$2"
            unhash -d "$2" 2>/dev/null
            print -r -- "Removed bookmark '$2'"
          fi ;;

    -h)   print -r -- "$usage" ;;
    -*)   print -u2 -r -- "$usage"; return 2 ;;

    *)    local target
          if ! _bm_exists "$1"; then
            print -u2 "No bookmark named '$1'"
            return 1
          fi
          target="$(readlink -f "$BOOKMARKS_DIR/$1" 2>/dev/null)"
          if [[ ! -d "$target" ]]; then
            print -u2 "Bookmark '$1' is broken -> $(readlink "$BOOKMARKS_DIR/$1")"
            return 1
          fi
          cd "$target" ;;
  esac
}

# --- completion ------------------------------------------------------------

_bm_complete() {
  local cur="${words[CURRENT]}"

  if [[ "$cur" == */* ]]; then
    local bm_name="${cur%%/*}"
    local rest="${cur#*/}"
    local bm_target
    bm_target="$(readlink -f "$BOOKMARKS_DIR/$bm_name" 2>/dev/null)"

    if [[ -n "$bm_target" ]]; then
      local -a candidates display
      local c rel
      candidates=(${bm_target}/${rest}*(N))
      for c in $candidates; do
        rel="${c#${bm_target}/}"
        [[ -d "$c" ]] && rel="${rel}/"
        display+=("$rel")
      done
      compadd -S '' -p "${bm_name}/" -- $display
      return
    fi
  fi

  local -a bookmarks
  bookmarks=("$BOOKMARKS_DIR"/*(N:t))
  compadd -S '/' -- $bookmarks
}
compdef _bm_complete bm

# Show only named directories (not users) when completing ~
zstyle ':completion::complete:-tilde-::' tag-order 'named-directories'

# Restore ~hash shortcuts from bookmarks on shell start (skip broken links)
() {
  local link target
  for link in "$BOOKMARKS_DIR"/*(N@); do
    target="$(readlink -f "$link" 2>/dev/null)"
    [[ -n "$target" ]] && hash -d "${link##*/}"="$target"
  done
}
