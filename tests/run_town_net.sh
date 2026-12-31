#!/bin/bash
# Two copies of the whole town: they see each other, sit down and finish a hand. Usage: tests/run_town_net.sh GODOT
cd "$(dirname "$0")/.."; d=$(mktemp -d); mkdir -p "$d"/{a,b}
run() { XDG_DATA_HOME=$d/$1 timeout 60 "$g" --headless --path . -s tests/test_town.gd -- "$2" > "$d/$1.log" 2>&1; echo "$2 exit $?" >> "$d/$1.log"; }
g=$1; run a host & sleep 1; run b join & wait
grep -hE "FAIL|ready in|SCRIPT ERROR|at: .*res://|checks|exit" "$d"/*.log
[ "$(cat "$d"/*.log | grep -c 'exit 0')" = 2 ] && ! grep -q "SCRIPT ERROR" "$d"/*.log && echo "TOWN NETWORK TEST PASSED"
rm -rf "$d"
