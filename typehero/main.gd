extends "res://board.gd"

const Hangul := preload("res://hangul.gd")
const RECORD := "user://combo_record.cfg"
const SETTINGS_FILE := "user://settings.cfg"
const AUDIO_BUSES := ["Music", "Effects"]
var dragging := -1

var latin_keys := ""
var caret_shown := false
var previous_mode := Mode.PLAY
var return_mode := Mode.PLAY
var record := ConfigFile.new()
var keep_records := true
var best_key: String:
	get: return "best_en" if game.english else "best"

func _ready() -> void:
	if keep_records:
		record.load(RECORD)
	game.hit.connect(_on_hit)
	game.missed.connect(_on_miss)
	game.effect.connect(_effect_sound)
	_load_settings()
	add_child(music)
	music.bus = AUDIO_BUSES[0]
	music.volume_db = -12
	var gains := {"attack":5,"hit":5,"fire":0,"ice":0,"word":-8,"curse":4,"break":1,"heal":-2}
	for name in gains:
		var player := AudioStreamPlayer.new()
		player.bus = AUDIO_BUSES[1]
		player.stream = load("res://assets/"+name+".wav")
		player.volume_db = gains[name]
		player.max_polyphony = 4
		add_child(player)
		sounds[name] = player
	answer.add_theme_font_override("font", FACE)
	for style in ["normal", "focus"]:
		answer.add_theme_stylebox_override(style, StyleBoxEmpty.new())
	answer.add_theme_color_override("font_color", Color("#18253f"))
	answer.add_theme_color_override("font_placeholder_color", Color("#707a90"))
	answer.add_theme_color_override("caret_color", Color.TRANSPARENT)
	answer.add_theme_color_override("selection_color", Color("#a8d3fa"))
	answer.text_changed.connect(_changed)
	answer.text_submitted.connect(func(_text): _submit())
	resized.connect(layout)
	layout()
	_menu()

func _load_settings() -> void:
	var config := ConfigFile.new()
	if keep_records and config.load(SETTINGS_FILE)==OK:
		for i in 2:
			var value = config.get_value("volume",AUDIO_BUSES[i],100)
			if value is int:
				levels[i] = clampi(value,0,100)
		# Browsers require a user gesture to enter fullscreen.
		fullscreen = not OS.has_feature("web") and config.get_value("display","fullscreen",false)==true
		if fullscreen:
			get_window().mode = Window.MODE_FULLSCREEN
	_apply_language(config.get_value("game","language","ko") == "en")
	for i in 2:
		if AudioServer.get_bus_index(AUDIO_BUSES[i]) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,AUDIO_BUSES[i])
		_apply_level(i)

func _save_settings() -> void:
	if not keep_records:
		return
	var config := ConfigFile.new()
	for i in 2:
		config.set_value("volume",AUDIO_BUSES[i],levels[i])
	config.set_value("display","fullscreen",fullscreen)
	config.set_value("game","language","en" if game.english else "ko")
	save_error = config.save(SETTINGS_FILE)!=OK

func _apply_language(english: bool) -> void:
	game.english = english
	best = record.get_value("game",best_key,0)
	latin_keys = ""
	answer.clear()
	answer.max_length = 7
	if english:
		for word in game.words:
			answer.max_length = maxi(answer.max_length,word.length())
	answer.placeholder_text = _t("단어 입력")
	answer.add_theme_font_size_override("font_size",25)

func _choose_language(english: bool) -> void:
	if game.english != english:
		_save_best()
		_apply_language(english)
		_save_settings()

func _apply_level(i: int) -> void:
	var bus := AudioServer.get_bus_index(AUDIO_BUSES[i])
	AudioServer.set_bus_mute(bus,levels[i]==0)
	AudioServer.set_bus_volume_db(bus,linear_to_db(maxi(levels[i],1)/100.0))

func _display_mode(enabled: bool) -> void:
	fullscreen = enabled
	get_window().mode = Window.MODE_FULLSCREEN if enabled else Window.MODE_WINDOWED
	_save_settings()

func _drag_to(x: float) -> void:
	var bar := _slider(dragging)
	levels[dragging] = clampi(roundi(100*(x-bar.position.x)/bar.size.x),0,100)
	_apply_level(dragging)

func _end_drag() -> void:
	if dragging<0:
		return
	if dragging==1:
		sounds.word.play()
	dragging = -1
	_save_settings()

func _confirm_reset() -> void:
	_end_drag()
	reset_prompt = true
	reset_selected = false
	reset_message = ""

func _finish_reset(confirmed: bool) -> void:
	reset_prompt = false
	if not confirmed:
		return
	var previous: int = record.get_value("game",best_key,0)
	record.set_value("game",best_key,0)
	if keep_records and record.save(RECORD)!=OK:
		record.set_value("game",best_key,previous)
		reset_message = "최고 기록을 초기화하지 못했습니다"
		return
	best = 0
	reset_message = "최고 기록을 초기화했습니다"

func _open_settings() -> void:
	reset_prompt = false
	reset_message = ""
	setting_row = 0
	_set_mode(Mode.PAUSE_SETTINGS if mode==Mode.PAUSED else Mode.SETTINGS)

func _close_settings() -> void:
	if mode==Mode.PAUSE_SETTINGS:
		pause_index = 0
		_set_mode(Mode.PAUSED)
	else:
		_menu()

func _settings_click(pos: Vector2) -> void:
	if reset_prompt:
		for i in 2:
			if _reset_choice(i).has_point(pos):
				_finish_reset(i==1)
		return
	var target := _setting_at(pos)
	if target<0:
		return
	setting_row = target
	match target:
		0,1:
			dragging = target
			_drag_to(pos.x)
		2: _display_mode(_display_button(1).has_point(pos))
		3: _confirm_reset()
		4: _close_settings()

func _settings_key(event: InputEventKey) -> void:
	var key := event.keycode
	if reset_prompt:
		if not event.echo:
			match key:
				KEY_LEFT, KEY_RIGHT: reset_selected = key==KEY_RIGHT
				KEY_ESCAPE: _finish_reset(false)
				KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: _finish_reset(reset_selected)
		return
	match key:
		KEY_UP, KEY_DOWN:
			setting_row = posmod(setting_row+(1 if key==KEY_DOWN else -1),5)
		KEY_LEFT, KEY_RIGHT:
			if setting_row<2:
				var i := setting_row
				levels[i] = clampi(levels[i]+(5 if key==KEY_RIGHT else -5),0,100)
				_apply_level(i)
				if i==1 and not event.echo:
					sounds.word.play()
				_save_settings()
			elif setting_row==2 and not event.echo:
				_display_mode(key==KEY_RIGHT)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if not event.echo:
				if setting_row==2:
					_display_mode(not fullscreen)
				elif setting_row==3:
					_confirm_reset()
				else:
					_close_settings()
		KEY_ESCAPE:
			if not event.echo:
				_close_settings()

var music := AudioStreamPlayer.new()
var sounds := {}

func _song(name: String, loop := false) -> void:
	music.stop()
	music.stream_paused = false
	music.stream = load("res://assets/"+name+".ogg")
	music.stream.loop = loop
	music.play()

func _menu(next := Mode.MENU) -> void:
	var theme := preload("res://assets/menu.wav")
	if music.stream != theme or not music.playing:
		music.stream = theme
		music.stream_paused = false
		music.play()
	$Venice.texture = art("stage_1_3")
	_set_mode(next)

func _restart() -> void:
	_menu(Mode.SELECT)

func _intro() -> void:
	music.stop()
	bursts.clear()
	notice_time = 0
	hero_notice_time = 0
	error_time = 0
	damage_time = 0
	strike = 0
	shake = 0
	latin_keys = ""
	answer.clear()
	$Venice.texture = art(["stage_1_3","stage_4_6","stage_7_9"][floori((game.stage-1)/3.0)])
	_set_mode(Mode.INTRO)

func _set_mode(next: Mode) -> void:
	_end_drag()
	mode = next
	for panel in glass:
		panel.visible = not compact and mode not in MENU_MODES
	answer.visible = mode == Mode.PLAY
	music.stream_paused = mode in [Mode.HELP,Mode.PAUSED,Mode.PAUSE_SETTINGS]
	if answer.visible:
		answer.grab_focus()
	else:
		answer.release_focus()
	queue_redraw()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_CLOSE_REQUEST]:
		_end_drag()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == Mode.PLAY:
		_pause()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_best()

func _exit_tree() -> void:
	for player: AudioStreamPlayer in sounds.values() + [music]:
		player.stop()
		player.stream = null
	if OS.has_feature("windows"):
		# Stop requests reach the mixer asynchronously. Keep it alive for one
		# more mix, with a timeout in case the audio device is unavailable.
		var stopped_at := Time.get_ticks_usec()
		while Time.get_ticks_usec() - stopped_at < 200_000:
			OS.delay_msec(2)
			var elapsed := Time.get_ticks_usec() - stopped_at
			if AudioServer.get_time_since_last_mix() * 1_000_000 < elapsed:
				break

func _save_best() -> void:
	if best > record.get_value("game", best_key, 0):
		record.set_value("game", best_key, best)
		if keep_records:
			record.save(RECORD)

func _pause() -> void:
	previous_mode = mode
	pause_index = 0
	_set_mode(Mode.PAUSED)
	_save_best()

func _pause_action(index: int) -> void:
	match index:
		0: _resume()
		1: _open_settings()
		2: _restart()
		3:
			menu_index = 0
			_menu()

func _help() -> void:
	return_mode = mode
	_set_mode(Mode.HELP)

func _resume() -> void:
	match mode:
		Mode.MENU:
			match menu_index:
				0: _restart()
				1: _set_mode(Mode.RULES)
				2: _open_settings()
				3: _set_mode(Mode.CREDITS)
				4: get_tree().quit()
		Mode.RULES, Mode.CREDITS: _menu()
		Mode.SELECT:
			game.reset(chosen)
			_intro()
		Mode.INTRO:
			_song("bgm%d" % (1+floori((game.stage-1)/3.0)),true)
			_set_mode(Mode.PLAY)
			if game.boss==8:
				_effect_sound("curse",game.SPELL[8])
		Mode.HELP: _set_mode(return_mode)
		Mode.PAUSED: _set_mode(previous_mode)
		Mode.OVER:
			if game_over_lock <= 0:
				_restart()
		Mode.CLEAR:
			if game.stage == 9:
				_restart()
			else:
				game.enter(game.stage+1)
				_intro()

func _finish(win: bool) -> void:
	_save_best()
	# A final submit can arrive just after the last word hits the ground.
	game_over_lock = 0.0 if win else 1.0
	_set_mode(Mode.CLEAR if win else Mode.OVER)
	_song("Victory" if win else "Death")

func _process(delta: float) -> void:
	if OS.has_feature("web"):
		fullscreen = get_window().mode == Window.MODE_FULLSCREEN
	if mode == Mode.OVER:
		game_over_lock = maxf(0.0, game_over_lock - delta)
	if mode in MENU_MODES:
		clock += delta
	if mode == Mode.PLAY:
		clock += delta
		var show_caret := not answer.text.is_empty() or answer.has_ime_text()
		if show_caret != caret_shown:
			caret_shown = show_caret
			answer.add_theme_color_override("caret_color", BLUE if show_caret else Color.TRANSPARENT)
		game.advance(delta)
		if game.hearts == 0:
			_finish(false)
		notice_time = maxf(0, notice_time - delta)
		hero_notice_time = maxf(0, hero_notice_time - delta)
		error_time = maxf(0, error_time - delta)
		damage_time = maxf(0, damage_time - delta)
		for i in range(bursts.size() - 1, -1, -1):
			bursts[i].age += delta
			if bursts[i].age > 0.65:
				bursts.remove_at(i)
	strike = maxf(0,strike-delta)
	shake = maxf(0,shake-delta)
	position = Vector2(randf_range(-1,1),randf_range(-1,1))*shake*32
	queue_redraw()

func _changed(value: String) -> void:
	if game.english:
		var width := FACE.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x
		# Leave room for the next letter before LineEdit scrolls the caret.
		var px := floori(25 * 240 / maxf(240,width))
		if answer.get_theme_font_size("font_size") != px:
			answer.add_theme_font_size_override("font_size",px)
			if answer.get_scroll_offset() != 0:
				var caret := answer.caret_column
				answer.caret_column = 0
				answer.caret_column = caret
		return
	if value != Hangul.compose(latin_keys):
		latin_keys = ""

func _submit() -> void:
	if mode != Mode.PLAY:
		return
	if answer.has_ime_text():
		answer.apply_ime()
	var word := answer.text
	if word.is_empty():
		return
	if not game.submit(word):
		error_time = 0.36
	else:
		error_time = 0
		best = maxi(best, game.score)
	answer.clear()
	latin_keys = ""
	if game.hp == 0:
		_finish(true)
	else:
		answer.grab_focus()

func _on_hit(drop: RoundState.Drop, points: int) -> void:
	bursts.append(Burst.new(drop,points))

func _on_miss(drop: RoundState.Drop) -> void:
	bursts.append(Burst.new(drop,-1))
	damage_time = 0.4
	shake = 0.32
	sounds.hit.play()

func _effect_sound(sound: String, message: String) -> void:
	if sound != "":
		sounds[sound].play()
	if sound == "attack":
		strike = 0.36
		shake = 0.28
	if message != "":
		if sound in ["word","ice","fire","heal"]:
			hero_notice = message
			hero_notice_time = 1.1
		else:
			notice = message
			notice_time = 1.1

func _input(event: InputEvent) -> void:
	if dragging>=0:
		if event is InputEventMouseMotion:
			_drag_to(get_local_mouse_position().x)
		elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
			_end_drag()
	if mode == Mode.MENU and event is InputEventMouseMotion:
		var hovered := _menu_at(get_local_mouse_position())
		if hovered >= 0:
			menu_index = hovered
	if mode == Mode.PAUSED and event is InputEventMouseMotion:
		var hovered := _pause_at(get_local_mouse_position())
		if hovered >= 0:
			pause_index = hovered
	if event is InputEventKey and event.pressed:
		if _key(event):
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var pos: Vector2 = get_local_mouse_position()
		if mode == Mode.MENU:
			var language := _language_at(pos)
			if language >= 0:
				_choose_language(language == 1)
			var clicked := _menu_at(pos)
			if clicked >= 0:
				menu_index = clicked
				_resume()
		elif mode in [Mode.SETTINGS,Mode.PAUSE_SETTINGS]:
			_settings_click(pos)
		elif mode == Mode.PAUSED:
			_pause_action(_pause_at(pos))
		elif mode == Mode.PLAY:
			if help_area.has_point(pos):
				_help()
			elif pause_area.has_point(pos):
				_pause()
			elif send_area.has_point(pos):
				_submit()
			elif not answer.get_rect().has_point(pos):
				answer.grab_focus()
			else:
				return
		elif mode == Mode.SELECT and not primary_area.has_point(pos):
			if back_area.has_point(pos):
				_menu()
			for i in cards.size():
				if cards[i].has_point(pos):
					chosen = i
		elif primary_area.has_point(pos):
			_resume()
		get_viewport().set_input_as_handled()

func _key(event: InputEventKey) -> bool:
	var key := event.keycode
	if key == KEY_F11:
		if not event.echo:
			_display_mode(not fullscreen)
		return true
	if mode in [Mode.SETTINGS,Mode.PAUSE_SETTINGS]:
		_settings_key(event)
		return true
	if mode == Mode.PAUSED:
		if key in [KEY_UP,KEY_DOWN]:
			pause_index = posmod(pause_index+(1 if key==KEY_DOWN else -1),PAUSE_LABELS.size())
		elif not event.echo and key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
			_pause_action(pause_index)
		elif not event.echo and key==KEY_ESCAPE:
			_resume()
		return true
	if mode == Mode.SELECT and key in [KEY_LEFT,KEY_RIGHT]:
		chosen = posmod(chosen + (1 if key==KEY_RIGHT else -1),3)
		return true
	if mode == Mode.MENU and key in [KEY_UP,KEY_DOWN]:
		menu_index = posmod(menu_index + (1 if key==KEY_DOWN else -1),menu_count)
		return true
	if mode == Mode.MENU and key in [KEY_LEFT,KEY_RIGHT]:
		_choose_language(key == KEY_RIGHT)
		return true
	if key == KEY_CTRL and mode == Mode.PLAY and not event.echo:
		game.ice()
		return true
	if key == KEY_ESCAPE:
		if not event.echo:
			if mode == Mode.PLAY:
				_pause()
			elif mode == Mode.INTRO:
				_restart()
			elif mode in [Mode.SELECT,Mode.RULES,Mode.CREDITS]:
				_menu()
			elif mode == Mode.HELP:
				_resume()
		return true
	if key == KEY_F1 and mode == Mode.PLAY:
		_help()
		return true
	var submit_key := key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
	if not answer.visible:
		if submit_key and not event.echo:
			_resume()
		return true
	if submit_key:
		if not event.echo:
			_submit()
		return true
	if key == KEY_TAB:
		return true
	if game.english:
		# Let LineEdit handle Latin input, selection and editing directly.
		return false
	if event.is_command_or_control_pressed() or event.alt_pressed or answer.has_ime_text():
		return false
	# On an English layout keep the raw keys for jamo-by-jamo backspace.
	if answer.has_selection() or answer.caret_column != answer.text.length():
		return false
	if key == KEY_BACKSPACE and not latin_keys.is_empty():
		latin_keys = latin_keys.left(-1)
	elif ((event.unicode >= 65 and event.unicode <= 90) or (event.unicode >= 97 and event.unicode <= 122)) and (answer.text.is_empty() or not latin_keys.is_empty()):
		var letter := String.chr(event.unicode)
		if latin_keys.length() >= 42:
			return true
		latin_keys += letter if letter in "REQTWOP" else letter.to_lower()
		if Hangul.compose(latin_keys).length() > 7:
			latin_keys = latin_keys.left(-1)
			return true
	else:
		return false
	answer.text = Hangul.compose(latin_keys)
	answer.caret_column = answer.text.length()
	_changed(answer.text)
	return true
