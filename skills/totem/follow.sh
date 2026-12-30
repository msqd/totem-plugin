#!/bin/sh
# Follow a cahier's flux. Usage: follow.sh '<flux URL from subscribe_totem>'
# Prints nothing on an empty poll. Stops, with one short line, on tour.submitted, on tour.reopened, on a resync
# whose current tour was sent, on a 301, 308, 400, 401, 403, 404 or 410, or when the server has not answered
# for 10 minutes. The cursor is kept per token, so running it again resumes the same subscription.
# An outage gets that notice once: a mark beside the cursor makes the next run wait, up to 900 s between tries,
# until a valid answer removes it.
url=$1
case $url in
  http*'/api/flux/'*'?after='*) ;;
  *) echo "usage: follow.sh '<flux URL>'" >&2; exit 2 ;;
esac
base=${url%\?*}; after=${url##*after=}; delay=1; since=''
dir=${XDG_STATE_HOME:-$HOME/.local/state}/totem-flux
[ -L "$dir" ] && { echo "flux: $dir is a symlink, refusing"; exit 1; }
(umask 077; mkdir -p "$dir") && chmod 700 "$dir" || exit 1
sum=$(printf '%s' "${base##*/}" | { sha256sum 2>/dev/null || shasum -a 256; } | sed 's/ .*//')
cur=$dir/$sum
[ -L "$cur" ] && { echo "flux: $cur is a symlink, refusing"; exit 1; }
[ -s "$cur" ] && after=$(sed -n '1p' "$cur")
down=$cur.down
[ -L "$down" ] && { echo "flux: $down is a symlink, refusing"; exit 1; }
tmp=$(umask 077; mktemp "$dir/poll.XXXXXX") || exit 1
napping=''
trap 'rm -f "$tmp"; [ -z "$napping" ] || kill $! 2>/dev/null' EXIT
trap 'exit 1' INT TERM HUP

# A sleep in the foreground would hold a stop signal back until its end.
nap() { napping=1; sleep "$1" & wait $!; napping=''; }

# fail <reason>: wait before the next try (1 s doubling to 60 s, to 900 s once the mark is there), give up after
# 10 minutes without a mark.
fail() {
  now=$(date +%s)
  [ -n "$since" ] || since=$now
  if [ ! -f "$down" ] && [ $((now - since)) -ge 600 ]; then
    (umask 077; : > "$down") 2>/dev/null
    echo "flux: no answer for 10 minutes, last: $1"; exit 1
  fi
  nap "$delay"
  cap=60; [ ! -f "$down" ] || cap=900
  delay=$((delay * 2)); [ "$delay" -le "$cap" ] || delay=$cap
}

# The server answered: the next outage gets its own notice.
back() { [ ! -f "$down" ] || rm -f "$down"; }

# save <cursor>
save() { (umask 077; printf '%s\n' "$1" > "$cur"); after=$1; back; }

while :; do
  started=$(date +%s)
  rc=0
  out=$(curl -s -g --max-time 40 -o "$tmp" -w '%{http_code}' "$base?after=$after") || rc=$?
  if [ "$rc" -ne 0 ]; then fail "curl exit $rc"; continue; fi
  code=$out
  case $code in
    200) ;;
    301|308|410)
      printf 'flux: stopped on HTTP %s: the server changed address, follow the procedure for a server move in the totem manual, subject host\n' "$code"
      exit 1 ;;
    404|400|401|403)
      printf 'flux: stopped on HTTP %s: %s\n' "$code" "$(sed -n '1p' "$tmp" | cut -c1-200)"
      [ "$code" = 404 ] && exit 0
      exit 1 ;;
    *) fail "HTTP $code"; continue ;;
  esac
  if [ ! -s "$tmp" ]; then
    since=''; delay=1; back
    # An empty answer that came back at once: wait out the second.
    [ "$(date +%s)" -gt "$started" ] || nap 1
    continue
  fi
  # Read lines only from a complete answer; every line must be whole.
  last=''; bad=''
  while IFS= read -r line; do
    case $line in
      '{"cursor":'[0-9]*,*'}') ;;
      *) bad=1; break ;;
    esac
    cursor=${line#'{"cursor":'}; cursor=${cursor%%[!0-9]*}
    last=$cursor
    case $line in
      "{\"cursor\":$cursor,\"type\":\"tour.submitted\""*)
        tour=${line#*'"tour":'}; tour=${tour%%[!0-9]*}
        save "$cursor"
        printf 'flux: tour.submitted, tour %s, cursor %s\n' "$tour" "$cursor"; exit 0 ;;
      "{\"cursor\":$cursor,\"type\":\"tour.reopened\""*)
        tour=${line#*'"tour":'}; tour=${tour%%[!0-9]*}
        save "$cursor"
        printf 'flux: tour.reopened, tour %s, cursor %s\n' "$tour" "$cursor"; exit 0 ;;
      "{\"cursor\":$cursor,\"type\":\"resync\""*)
        # The current tour is the last one of the state; a `submittedAt` in it means a send, not reopened since.
        tail=$(printf '%s\n' "$line" | sed 's/.*{"tour":\([0-9]*\),"fields":/\1,/')
        case $tail in
          *'"submittedAt":"'*)
            save "$cursor"
            printf 'flux: resync, tour %s, cursor %s\n' "${tail%%,*}" "$cursor"; exit 0 ;;
        esac ;;
    esac
  done < "$tmp"
  if [ -n "$bad" ] || [ -z "$last" ]; then fail "unreadable answer"; continue; fi
  since=''; delay=1
  save "$last"
done
