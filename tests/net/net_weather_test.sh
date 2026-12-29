#!/bin/sh
# Host and guest of tests/net/net_weather_test.tscn on this machine. Usage: tests/net/net_weather_test.sh <godot>
cd "$(dirname "$0")/../.." || exit 1
timeout 90 "$1" --headless --path . res://tests/net/net_weather_test.tscn -- --host 2>&1 | grep "net_weather_test\|guest\|SCRIPT.*Invalid" &
sleep 8
timeout 90 "$1" --headless --path . res://tests/net/net_weather_test.tscn -- --join 2>&1 | grep "SCRIPT.*Invalid"
wait
