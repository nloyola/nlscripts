#!/usr/bin/env bash
# Tests wake-monitors against a fake ssh that plays back hyprctl output.
# Nothing here reaches another host.
#
# WAKE_MONITORS_BIN points the suite at another copy, e.g. an older revision.

set -uo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
script="${WAKE_MONITORS_BIN:-$script_dir/wake-monitors}"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/wake-monitors-test.XXXXXX")
trap 'rm -rf "$tmp"' EXIT

failures=0

# fake_ssh <exit> <stdout>: an ssh that logs its args and prints stdout.
fake_ssh() {
    cat >"$tmp/ssh" <<EOF
#!/bin/sh
printf '%s\n' "\$@" >"$tmp/args"
printf '%s' '$2'
exit $1
EOF
    chmod +x "$tmp/ssh"
}

# run_case <name> <want_exit> <want_stdout_substring>
run_case() {
    out=$(WAKE_MONITORS_SSH="$tmp/ssh" "$script" "${host_arg[@]}" 2>"$tmp/err")
    got=$?
    if [ "$got" -eq "$2" ] && [[ $out == *"$3"* ]]; then
        printf 'ok - %s\n' "$1"
    else
        printf 'not ok - %s (exit %s, out %q, err %q)\n' "$1" "$got" "$out" "$(cat "$tmp/err")"
        failures=$((failures + 1))
    fi
}

both_on='Monitor DP-2 (ID 1):
	dpmsStatus: 1
Monitor DP-1 (ID 0):
	dpmsStatus: 1
'
one_off='Monitor DP-2 (ID 1):
	dpmsStatus: 1
Monitor DP-1 (ID 0):
	dpmsStatus: 0
'

host_arg=()
fake_ssh 0 "$both_on"
run_case "both monitors on exits 0" 0 "asterix: DP-1 on"
if grep -qx asterix "$tmp/args"; then
    printf 'ok - host defaults to asterix\n'
else
    printf 'not ok - host defaults to asterix\n'; failures=$((failures + 1))
fi

fake_ssh 0 "$one_off"
run_case "a monitor still off exits 1" 1 "asterix: DP-1 OFF"

host_arg=(gudrun)
fake_ssh 0 "$both_on"
run_case "named host is reported" 0 "gudrun: DP-2 on"

host_arg=()
fake_ssh 255 ""
run_case "unreachable host exits 2" 2 ""

fake_ssh 3 ""
run_case "no Hyprland instance exits 2" 2 ""

fake_ssh 0 "garbage"
run_case "no monitors in output exits 2" 2 ""

host_arg=(a b)
run_case "two hosts is a usage error" 2 ""

[ "$failures" -eq 0 ] || { echo "$failures failed"; exit 1; }
