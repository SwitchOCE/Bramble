extends AudioStreamPlayer
## One voice on the trial itself. The menu and the game can both leave the
## tree while a card is still landing. Render the two takes with tools/sound/menu.py.

const DIRECTORY := "res://tools/shop_trial/grove_menu_sound/"


func _ready() -> void:
	name = "MenuSound"
	bus = SoundPlayer.BUS


func deal() -> void:
	_gesture("deal")


func retry() -> void:
	_gesture("retry")


func _gesture(cue: String) -> void:
	if Sound.table.is_empty() or GameSettings.muted() or GameSettings.volume() <= 0.0:
		return
	if stream == null or stream.resource_name != cue:
		var take := AudioStreamWAV.load_from_file(DIRECTORY + cue + ".wav")
		if take == null:
			return
		take.resource_name = cue
		stream = take
	play()
