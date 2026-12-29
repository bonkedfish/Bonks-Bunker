# StopBuilders - D-227: ends the manager of rebuild_many (the tiles it started finish by themselves), with --all the tiles too. Only those: found by their scene name in the
# command line. Log: tests/_look/stop_builders.txt (what still runs, with its tile and memory, and how much memory the PC has free). Windows only. Depends on: nothing.
extends Node


func _ready() -> void:
	var out := []
	if not "--look" in OS.get_cmdline_user_args():
		var like := "*rebuild_*.tscn*" if "--all" in OS.get_cmdline_user_args() else "*rebuild_many.tscn*"
		OS.execute("powershell", ["-NoProfile", "-Command", "Get-CimInstance Win32_Process | Where-Object { $_.Name -like 'Godot*' -and $_.CommandLine -like '%s' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force; 'stopped ' + $_.ProcessId }" % like], out, true)
	OS.execute("powershell", ["-NoProfile", "-Command", "Get-CimInstance Win32_Process | Where-Object { $_.Name -like 'Godot*' } | ForEach-Object { '' + $_.ProcessId + ' ' + [int]($_.PrivatePageCount/1MB) + ' MB ' + $_.CommandLine.Substring([Math]::Max(0, $_.CommandLine.Length - 90)) }; Get-CimInstance Win32_OperatingSystem | ForEach-Object { 'free ' + [int]($_.FreePhysicalMemory/1024) + ' of ' + [int]($_.TotalVisibleMemorySize/1024) + ' MB' }; Get-Process | Sort-Object PrivateMemorySize64 -Descending | Select-Object -First 8 | ForEach-Object { $_.ProcessName + ' ' + [int]($_.PrivateMemorySize64/1MB) }"], out, true)
	var f := FileAccess.open("res://tests/_look/stop_builders.txt", FileAccess.WRITE)
	f.store_string("\n".join(out))
	f.close()
	get_tree().quit()
