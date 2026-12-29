#!/bin/sh
# Host and guest of tests/fight_net_test.tscn on this machine. Usage: tests/fight_net_test.sh <godot>
cd "$(dirname "$0")/.." || exit 1
timeout 920 "$1" --headless --path . res://tests/fight_net_test.tscn -- --host 2>&1 | grep "fight_net_test\|SCRIPT" &
sleep 1
timeout 920 "$1" --headless --path . res://tests/fight_net_test.tscn -- --join 2>&1 | grep "guest:\|SCRIPT"
wait
