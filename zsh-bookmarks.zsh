# zsh-bookmarks - lightweight bookmark manager for Zsh 
# Copyright (c) 2026 HyperbolicSpaceApps OÜ
# MIT License — see LICENSE for details
BOOKMARKS_DIR="$HOME/.bookmarks"

bm() {
  _usage() {
    echo "Usage:"
    echo "  bm [option|name]"
    echo
    echo "Options:"
    echo "  <enter>          list bookmark names"
    echo "  <tab>            bookmark name autocomplete"
    echo "  <name>           cd to bookmark"
    echo "  -n <name> <path> create bookmark"
    echo "  -r <name>        remove bookmark"
    echo "  -a               detailed list (name → destination)"
    echo "  -h               show this help"
    echo
  }
  
  case "$1" in
    "")   # Plain bm → list names only, navigable with tab/arrows via completion menu
          ls "$BOOKMARKS_DIR" ;;

	-a)   # bm -a → detailed list (name → destination)
	      for link in "$BOOKMARKS_DIR"/*(N@); do
	        printf "%s -> %s\n" \
	          "${link##*/}" \
	          "$(readlink -f "$link")"
	      done ;;

    -n)   # bm -n <name> <path> → new bookmark (was -a)
          if [[ -z "$2" || -z "$3" ]]; then
            echo "Usage: bm -n <name> <path>"
          elif [[ -e "$BOOKMARKS_DIR/$2" ]]; then
            echo "Bookmark '$2' already exists → $(readlink -f "$BOOKMARKS_DIR/$2")"
            echo "Remove it first with: bm -r $2"
          else
            ln -s "$3" "$BOOKMARKS_DIR/$2" \
              && echo "file://$3 $2" >> "$HOME/.config/gtk-3.0/bookmarks" \
              && echo "Bookmark '$2' -> $3"
          fi ;;

    -r)   # bm -r <name> → remove bookmark
          if [[ -z "$2" ]]; then
            echo "Usage: bm -r <name>"
          elif [[ -e "$BOOKMARKS_DIR/$2" ]]; then
            echo "Bookmark '$2' already exists → $(readlink -f "$BOOKMARKS_DIR/$2")"
            echo "Remove it first with: bm -r $2"
          else
            rm "$BOOKMARKS_DIR/$2" \
              && sed -i "/ $2$/d" "$HOME/.config/gtk-3.0/bookmarks" \
              && echo "Removed bookmark '$2'"
          fi ;;

    -h)   _usage ;;
    -*)   _usage ;;
    *)    # bm <name> → go to bookmark
          local target
          target="$(readlink -f "$BOOKMARKS_DIR/$1" 2>/dev/null)"
          if [[ -z "$target" ]]; then
            echo "No bookmark named '$1'"
          else
            cd "$target"
          fi ;;
  esac
}

# Tab completion: show only bookmark names, with interactive menu
_bm_complete() {
  local cur="${words[CURRENT]}"

  # If the argument contains a slash, resolve the bookmark prefix
  # and complete paths beneath it
  if [[ "$cur" == */* ]]; then
    local bm_name="${cur%%/*}"          # e.g. "projects"
    local rest="${cur#*/}"              # e.g. "" or "foo/bar"
    local bm_target
    bm_target="$(readlink -f "$BOOKMARKS_DIR/$bm_name" 2>/dev/null)"

    if [[ -n "$bm_target" ]]; then
      # Build candidates: subdirs (and files if you want) under the bookmark
      local base="$bm_target/$rest"
      local prefix="${rest:+${rest%/*}/}"   # directory portion of rest

      local -a candidates
      # Use glob to list entries under base* — trailing slash forces dirs only
      # Remove the resolved prefix so display shows relative path from bookmark
      candidates=(${bm_target}/${rest}*(N))   # N = no error if no match

      local -a display
      for c in $candidates; do
        local rel="${c#${bm_target}/}"
        [[ -d "$c" ]] && rel="${rel}/"
        display+=("$rel")
      done

      compadd -S '' -p "${bm_name}/" -- $display
      return
    fi
  fi

  # Default: complete bookmark names
  local -a bookmarks
  bookmarks=(${(f)"$(ls "$BOOKMARKS_DIR")"})
  compadd -S '/' -- $bookmarks   # append / so next Tab dives into the bookmark
}
compdef _bm_complete bm

# Show only named directories (not users) when completing ~
zstyle ':completion::complete:-tilde-::' tag-order 'named-directories'

# Restore ~hash shortcuts from bookmarks on shell start
for link in "$BOOKMARKS_DIR"/*(N@); do
  hash -d "${link##*/}"="$(readlink -f "$link")"
done
