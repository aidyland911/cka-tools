#!/usr/bin/env bash
# Usage: tests/check-image.sh IMAGE
# Runs the same checks against either image, with no network.
set -euo pipefail
image=${1:?usage: $0 IMAGE}

timeout 120 docker run --rm --network none "$image" verify-cka-tools

timeout 120 docker run --rm -i --network none -e SHOW_LOG "$image" bash -s <<'EOF'
failed=0
check() { # check DESCRIPTION COMMAND...
  local name=$1; shift
  if "$@" >/tmp/out 2>&1 </dev/null; then echo "ok    $name"
  else echo "FAIL  $name"; sed 's/^/      /' /tmp/out; failed=1; fi
}
in_login_shell()  { timeout 20 bash -lic "$1"; }
in_plain_shell()  { timeout 20 bash -ic "$1"; }
tmux_works() {
  tmux new-session -d -s t || return 1
  sleep 1
  tmux list-keys | grep -q tmux-logging || { echo "logging plugin not loaded"; return 1; }
  tmux list-keys -T copy-mode-vi | grep -E ' y +send-keys -X copy-selection-and-cancel' || { echo "y does not copy"; return 1; }
  tmux kill-server
}
fk_works() {
  THEFUCK_REQUIRE_CONFIRMATION=false in_login_shell 'history -s "git brnch"
fk' 2>&1 | tee /dev/stderr | grep -q "git branch"
}
logging_is_readable() {
  local log long="echo $(printf 'word%.0s-' {1..40})end"
  tmux new-session -d -s log -x 100 -y 30 && sleep 3
  tmux run-shell -t log ~/tmux-logging/scripts/toggle_logging.sh; sleep 1
  tmux send-keys -t log 'echo wrong' BSpace BSpace BSpace BSpace BSpace 'fixed' Enter; sleep 1
  tmux send-keys -t log 'vim /tmp/in-vim' Enter; sleep 1
  tmux send-keys -t log 'iINSIDE-VIM' Escape ':q!' Enter; sleep 1
  tmux send-keys -t log "$long" Enter; sleep 1
  tmux send-keys -t log C-r; sleep 1
  tmux send-keys -t log 'echo fixed'; sleep 1
  tmux send-keys -t log Enter; sleep 1
  tmux send-keys -t log Enter; sleep 1
  tmux run-shell -t log ~/tmux-logging/scripts/toggle_logging.sh; sleep 1
  tmux kill-session -t log
  log=$(ls ~/tmux-*.log) && cat "$log"
  [ "$(grep -c 'echo fixed$' "$log")" = 2 ] && [ "$(grep -c '^fixed$' "$log")" = 2 ] \
    && grep -qF "$long" "$log" && ! grep -q INSIDE-VIM "$log" \
    && [ "$(cat -s "$log" | wc -l)" = "$(wc -l < "$log")" ] \
    && ! grep -q "$(printf '[\033\010]')" "$log"
}
manifest() { kubectl create deployment web --image=nginx --dry-run=client -o json; }
neat_works() { manifest | kubectl neat -o json | jq -e '.metadata.name == "web" and (has("status") | not)'; }
jless_opens() {
  manifest > /tmp/web.json
  tmux new-session -d -s j -x 100 -y 30 'jless /tmp/web.json' && sleep 1
  local key
  for key in / image Enter p P; do tmux send-keys -t j "$key"; sleep 0.7; done
  tmux capture-pane -p -t j; tmux kill-session -t j
}
jless_prints_path() { jless_opens | tee /dev/stderr | grep -F '.spec.template.spec.containers[0].image'; }
jless_copies() {
  tmux new-session -d -s y -x 100 -y 30 'jless /tmp/web.json' && sleep 1
  local key
  for key in / image Enter y y; do tmux send-keys -t y "$key"; sleep 0.7; done
  tmux capture-pane -p -t y | tail -2
  local copied; copied=$(tmux show-buffer); tmux kill-session -t y
  echo "copied: $copied"; [ "$copied" = '"nginx"' ]
}
lnav_reads_logs() {
  printf '2026-01-01T10:00:00 INFO start\n2026-01-01T10:00:01 ERROR boom\n' > /tmp/app.log
  timeout 20 lnav -n -c ':filter-in boom' /tmp/app.log | tee /dev/stderr | grep boom
}
check "runs as student"               test "$(id -un):$(id -u)" = student:1000
check "passwordless sudo"             sudo -n true
check "home and .kube are writable"   touch ~/.x ~/.kube/x ~/.cache/x ~/.config/x ~/.cache/pomo/x /work/x
check "aliases in a login shell"      in_login_shell 'alias k kgp kgsvc tl fk && type fuck'
check "aliases in a plain shell"      in_plain_shell 'alias k kgp kgsvc tl fk && type fuck'
check "functions"                     in_login_shell 'declare -F ksetns kshell krunbb kj kjr ompon ompoff'
check "kubectl completion"            in_login_shell 'complete -p k && declare -F __start_kubectl'
check "fzf key bindings"              in_login_shell 'declare -F __fzf_history__'
check "starship prompt"               in_login_shell 'declare -F starship_precmd'
check "vim settings"                  grep -q 'set expandtab' ~/.vimrc
check "kubectl neat"                  neat_works
check "jless opens and prints a path" jless_prints_path
check "jless yy copies"               jless_copies
check "lnav reads and filters logs"   lnav_reads_logs
ls_is_coloured() {
  mkdir -p /tmp/colour/dir
  tmux new-session -d -s c "bash -l" && sleep 3
  tmux send-keys -t c 'ls /tmp/colour' Enter; sleep 1
  tmux capture-pane -e -p -t c | cat -v | tee /dev/stderr | grep -E '\[[0-9;]*34m.*dir'
  local found=$?; tmux kill-session -t c; return $found
}
check "ls is coloured in a terminal"  ls_is_coloured
prompt_switches() {
  local on off
  tmux new-session -d -s p -x 120 -y 40 "bash -l" && sleep 3
  tmux send-keys -t p 'clear; ompon' Enter; sleep 2
  tmux send-keys -t p 'echo typed' Enter; sleep 1
  on=$(tmux capture-pane -p -t p)
  tmux send-keys -t p 'ompoff' Enter; sleep 3
  off=$(tmux capture-pane -p -t p | grep -v '^$' | tail -1); tmux kill-session -t p
  echo "$on"; echo "after ompoff: $off"
  [[ $on == *student@* && $on == *typed* && $off == *➜* && $off != *student@* ]]
}
check "ompon and ompoff"              prompt_switches
check "ncdu scans a folder"           ncdu -0 -o /dev/null /etc/bashrc.d
check "thefuck runs"                  thefuck --version
check "fk corrects a typo"            fk_works
check "tldr runs"                     tldr --version
check "lolcat runs"                   bash -c 'echo hi | lolcat'
check "pomo runs"                     pomo --help
check "banner runs"                   figurine -f 3d.flf cka
check "tmux logging and copy keys"    tmux_works
check "tmux log is readable"         logging_is_readable
${SHOW_LOG:+cat /tmp/out}
exit $failed
EOF
