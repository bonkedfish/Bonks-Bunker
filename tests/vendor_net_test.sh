#!/bin/sh
# Host and guest of tests/vendor_net_test.tscn on this machine. Usage: tests/vendor_net_test.sh <godot>
cd "$(dirname "$0")/.." || exit 1
timeout 60 "$1" --headless --path . res://tests/vendor_net_test.tscn -- --host 2>&1 | grep "vendor_net_test\|SCRIPT" &
sleep 3
timeout 60 "$1" --headless --path . res://tests/vendor_net_test.tscn -- --join 2>&1 | grep "guest:\|SCRIPT"
wait
