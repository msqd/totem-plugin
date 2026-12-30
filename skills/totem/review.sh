# setup : functions rule, copy and review, show a script, run it after confirmation, keep and copy its output
# Your aliases are off while the functions are defined, and back at the end of this file.
# A shell such as dash stops here: it could not read what follows. zsh can, and `review` answers there.
[ -n "${BASH_VERSION:-}${ZSH_VERSION:-}" ] || { echo "review: needs bash, run bash first"; return 1; }
_rv_aliases=$(\shopt -p expand_aliases 2>/dev/null) || :; \shopt -u expand_aliases 2>/dev/null
rule() {
  local w=$(\tput cols 2>/dev/null || \echo 80) a b n; n=$(( w - ${#1} - 2 )); [ "$n" -ge 2 ] || n=2
  printf -v a '%*s' "$(( n / 2 ))" ''; a=${a// /─}; printf -v b '%*s' "$(( n - n / 2 ))" ''; b=${b// /─}
  printf '\n\033[90m%s\033[0m \033[1;%sm%s\033[0m \033[90m%s\033[0m\n\n' "$a" "${2:-36}" "$1" "$b"
}
# copy a file, and say no more than what is known: nothing tells whether a terminal took what it was sent
copy() {
  local data
  if type -P pbcopy >/dev/null; then
    pbcopy < "$1" && echo "Output copied, also in $1" && return
  elif [ -n "${TMUX:-}" ]; then
    tmux load-buffer -w "$1" && echo "Output in the tmux buffer and sent to the clipboard of the terminal:" \
      "check it when you paste, it is also in $1" && return
  else
    data=$(\base64 < "$1" | \tr -d '\n'); [ -n "$data" ] &&
      { printf '\033]52;c;%s\a' "$data" > /dev/tty; } 2>/dev/null &&
      echo "Output sent to the clipboard of the terminal, which may ignore or cut it:" \
        "check it when you paste, it is also in $1" && return
  fi
  echo "Output not copied, it is in $1"
}
# true when a file is UTF-8 with no control byte but tab and newline, no C1 code, no bidirectional character
# (compared once converted: an iconv may replace a bad byte rather than fail)
plain() {
  [ "$(LC_ALL=C tr -d '\11\12\40-\176\200-\377' < "$1" | wc -c)" -eq 0 ] &&
    iconv -f UTF-8 -t UTF-8 < "$1" 2>/dev/null | cmp -s - "$1" &&
    [ "$(LC_ALL=C grep -c -e $'\xc2[\x80-\x9f]' -e $'\xd8\x9c' -e $'\xe2\x80[\x8e\x8f\xaa-\xae]' \
      -e $'\xe2\x81[\xa6-\xa9]' "$1")" = 0 ]
}
# review runs in a subshell, the parentheses: what it sets, its exits and its traps are not those of your terminal.
# Its variables start with _rv_ and it leaves IFS alone, so that the script gets your environment as it is.
review() (
  # Off here, as they would export its names, or end it half-way: your set -a, -e and -u, and your aliases.
  set +aeu; unalias -a
  stop() { echo "review: $1, nothing run"; exit 1; }
  # bash reads the file BASH_ENV names before a script, the one of the point or a program such as bat: code that would
  # not be shown. Emptied and exported so, as `unset` would uncover an exported value under a prefix or a local one. A
  # read-only one is refused further down, once the earlier log is gone.
  _rv_env=""; (export BASH_ENV=) 2>/dev/null && export BASH_ENV= || _rv_env=read-only
  [ -n "${BASH_VERSION:-}" ] || stop "needs bash, run bash first"
  case $1 in ""|*[!A-Za-z0-9._-]*) stop "bad point name, it takes letters, digits, . _ and - only" ;; esac
  [ -n "${XDG_STATE_HOME:-$HOME}" ] || stop "neither HOME nor XDG_STATE_HOME is set"
  # The logs stay in a folder of this account alone, as the cursor of follow.sh: what another one wrote is never read.
  _rv_state="${XDG_STATE_HOME:-$HOME/.local/state}/totem"
  (umask 077; mkdir -p "$_rv_state") 2>/dev/null && [ ! -L "$_rv_state" ] && [ -d "$_rv_state" ] &&
    [ -O "$_rv_state" ] && chmod 700 "$_rv_state" || stop "$_rv_state is not a folder that you alone can write in"
  # The log of an earlier run goes first: whatever is refused next, it is not taken for the one of this run.
  _rv_log="$_rv_state/review-$1.log"; rm -f "$_rv_log" 2>/dev/null || stop "cannot replace $_rv_log"
  [ -z "$_rv_env" ] || stop "BASH_ENV is read-only, bash would run what it names"
  type -P iconv >/dev/null || stop "needs the program iconv, which is not on this machine"
  type -P cmp >/dev/null || stop "needs the program cmp, which is not on this machine"
  _rv_dir=$(mktemp -d "$_rv_state/run.XXXXXX") || stop "cannot write in $_rv_state"
  # Whatever the way out, the copy of the script is removed and a terminal stopped at the question shows its keys again.
  _rv_tty=$(stty -g 2>/dev/null)
  trap 'rm -rf "$_rv_dir"; [ -z "$_rv_tty" ] || stty "$_rv_tty" 2>/dev/null' EXIT
  trap 'echo; echo "review: interrupted"; exit 130' INT TERM HUP
  # Ctrl-\\: without a trap it ends this shell at once, and the copy stays.
  trap 'echo; echo "review: quit"; exit 131' QUIT

  _rv_why="control or bidirectional characters, or bytes that are not UTF-8,"
  printf '%s' "$@" > "$_rv_dir/words" && plain "$_rv_dir/words" && (IFS=; [[ "$*" != *[$'\t\n']* ]]) ||
    stop "$_rv_why in the title or arguments"

  # What is shown and run is this copy: a change of the file in between changes nothing.
  _rv_script="$_rv_dir/script.sh"; command cat 2>/dev/null < "$2" > "$_rv_script" || stop "cannot read $2"
  [ "$(LC_ALL=C grep -c $'\r$' "$_rv_script")" = 0 ] ||
    stop "$2 has CRLF line endings: the shell would take the carriage return as part of each command"
  plain "$_rv_script" || stop "$_rv_why in $2: what is shown would not be what runs"
  # A first line that names another shell, or an option, would not be obeyed: bash is given the file.
  _rv_first=""; IFS= read -r _rv_first < "$_rv_script"
  _rv_ok='^#![[:blank:]]*(/(usr/)?bin/(ba)?sh|/usr/bin/env[[:blank:]]+bash)[[:blank:]]*$'
  [[ $_rv_first != '#!'* || $_rv_first =~ $_rv_ok ]] ||
    stop "$2 starts with a #! line that review does not take: it runs it with bash and takes no other\
 interpreter nor option, only #!/bin/sh, #!/bin/bash, #!/usr/bin/sh, #!/usr/bin/bash, #!/usr/bin/env bash or no such\
 line (an option goes in the script, as set -e)"
  [ "$(head -c 4 "$_rv_script")" != %PDF ] || stop "$2 starts as a PDF, which bat does not show"

  # The program itself (type -P), never a function of that name, and without your settings, which may hide lines.
  # Behind wait: bash drops a Ctrl-C that comes as a program it runs in front ends by itself.
  if _rv_bat=$(type -P bat || type -P batcat); then "$_rv_bat" --no-config --paging=never "$_rv_script"
  else command cat "$_rv_script"; fi & wait "$!" || stop "$2 could not be shown"
  _rv_point=$1 _rv_title=${3:-${2##*/}} _rv_args="" _rv_color=32; echo
  # From here on, "$@" is the arguments of the script alone.
  if [ "$#" -gt 3 ]; then shift 3; printf -v _rv_args '%q ' "$@"; echo "Arguments: $_rv_args"; else shift "$#"; fi
  # Keys typed before the question are no answer: drop them until a second goes by without one.
  while IFS= read -rsn1 -t 1 _rv_key; do :; done
  printf 'Run %s? [y = yes, any other key = cancel] ' "$_rv_point"; IFS= read -rsn1 _rv_key; echo
  case $_rv_key in y|Y|o|O) ;; *) echo "cancelled"; exit 1 ;; esac

  (umask 077; echo "$_rv_point · $_rv_title · $(date '+%Y-%m-%d %H:%M:%S %z')" > "$_rv_log") 2>/dev/null ||
    stop "cannot write $_rv_log"
  echo "Log: $_rv_log"; rule "$_rv_point · $_rv_title"
  [ -z "$_rv_args" ] || echo "Arguments: $_rv_args" >> "$_rv_log"
  # Ctrl-C during the run is meant for the script. tee ignores it (-i): a tee ended by it would take the script down at
  # the first line its clean up writes. review catches it too, and goes on to write the exit code.
  trap : INT
  _rv_start=$SECONDS; command bash "$_rv_script" "$@" 2>&1 | command tee -ai "$_rv_log"
  _rv_codes=("${PIPESTATUS[@]}")
  _rv_end="exit ${_rv_codes[0]}, $(( SECONDS - _rv_start )) s"; [ "${_rv_codes[0]}" = 0 ] || _rv_color=31
  rule "$_rv_point · $_rv_end" "$_rv_color"
  # The exit code has its own line, even after an output that does not end with a newline.
  [ "${_rv_codes[1]}" = 0 ] && { [ "$(tail -c 1 "$_rv_log" | wc -l)" -eq 1 ] || echo >> "$_rv_log"; } &&
    echo "$_rv_end" >> "$_rv_log" ||
    { echo "review: $_rv_log is not complete, copy the output from the screen"; exit "${_rv_codes[0]}"; }
  copy "$_rv_log"
  exit "${_rv_codes[0]}"
)
# usage : review CR-x script.sh 'Title' 'arg1' 'arg2' ; title and arguments are optional, but arguments need a title
# before them ('' shows the file name)
if alias review >/dev/null 2>&1; then echo 'review is an alias of yours: type \review to call the function'; fi
eval "$_rv_aliases"; unset _rv_aliases
