# Procs - what the game copies started by the tools are doing right now (a hung test start): CPU time, memory, answering or not, window title.
# Arg --stop ends the ones that run from BonksAlpha (made by export_local) and nothing else. Log: tests/_look/procs.txt. Windows only. Depends on: nothing.
extends Node


func _ready() -> void:
	var out := []
	var cmd := "Get-Process BonksBunker,Godot* -ErrorAction SilentlyContinue | Select-Object Id,ProcessName,StartTime,CPU,@{n='MB';e={[int]($_.WorkingSet64/1MB)}},Responding,MainWindowTitle,Path,@{n='Threads';e={($_.Threads | Group-Object WaitReason | ForEach-Object { $_.Name + ':' + $_.Count }) -join ' '}} | Format-List | Out-String -Width 300"
	OS.execute("powershell", ["-NoProfile", "-Command", cmd], out, true)
	OS.delay_msec(4000)
	OS.execute("powershell", ["-NoProfile", "-Command", "Get-Process BonksBunker -ErrorAction SilentlyContinue | Select-Object Id,CPU | Out-String"], out, true)
	if "--stop" in OS.get_cmdline_user_args():
		OS.execute("powershell", ["-NoProfile", "-Command", "Get-Process BonksBunker -ErrorAction SilentlyContinue | Where-Object { $_.Path -like '*BonksAlpha*dev-*' } | Stop-Process -Force"], out, true)
	var f := FileAccess.open("res://tests/_look/procs.txt", FileAccess.WRITE)
	f.store_string("\n".join(PackedStringArray(out)))
	f.close()
	get_tree().quit()
