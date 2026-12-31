#!/bin/bash
# Two or three copies of the game play Flesh Poker over the network. One drops out in the middle of a bet and returns.
# Usage: tests/run_net_test.sh GODOT [SECONDS]
cd "$(dirname "$0")/.."; g=$1; s=${2:-20}; d=$(mktemp -d)
run() { HOME=$d/$1 XDG_DATA_HOME=$d/$1 timeout $((s + 25)) "$g" --headless --path . -s tests/net_player.gd -- "${@:2}" > "$d/$1.log" 2>&1; }
mkdir -p "$d"/{a,b,c}
run a host Ann $((s + 2)) & sleep 1.5
run b join Bob "$s" drop & run c join Cat "$s" & wait
grep -hE "REPORT|refusals|FAIL|ERROR|ended|at: " "$d"/*.log
fail=0
[ "$(grep -hc REPORT "$d"/*.log | paste -sd+ | bc)" = 3 ] || { echo "FAIL: not everybody finished"; fail=1; }
grep -hqE "SCRIPT ERROR|leaks=[1-9]|problems=\[\"" "$d"/*.log && { echo "FAIL: errors, visible cards or a broken ledger"; fail=1; }
grep -hq "dropped=true back=true" "$d/b.log" || { echo "FAIL: the dropped player did not get back in"; fail=1; }
[ "$(grep -ho 'sum=.*' "$d"/*.log | sort -u | wc -l)" = 1 ] || { echo "FAIL: players disagree about who has which part"; fail=1; }
[ $fail = 0 ] && echo "NETWORK TEST PASSED"; rm -rf "$d"; exit $fail
