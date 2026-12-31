#!/bin/bash
# Several copies of the whole town: they see each other, sit down and finish a hand. With more than two, one drops out mid-hand.
# Usage: tests/run_town_net.sh GODOT [HOW_MANY, 2 to 6]
cd "$(dirname "$0")/.."; d=$(mktemp -d); g=$1; n=${2:-2}
run() { mkdir -p "$d/$1"; XDG_DATA_HOME=$d/$1 timeout 110 "$g" --headless --path . -s tests/test_town.gd -- "$1" "$n" > "$d/$1.log" 2>&1; echo "$1 exit $?" >> "$d/$1.log"; }
run host & sleep 1; for i in $(seq $((n - 1))); do run "join$i" & done; wait
grep -hE "FAIL|ready in|SCRIPT ERROR|at: .*res://|checks|exit [0-9]" "$d"/*.log
[ "$(cat "$d"/*.log | grep -c 'exit 0$')" = "$n" ] && ! grep -q "SCRIPT ERROR" "$d"/*.log && echo "TOWN NETWORK TEST PASSED with $n"
rm -rf "$d"
