extends SceneTree

const Battle := preload("res://round.gd")
var failures := 0

func check(value: bool, label: String):
	if not value:
		failures += 1
		printerr("FAIL ",label)

func _initialize():
	run.call_deferred()

func check_english_words() -> void:
	var ko := Battle.new()
	var en := Battle.new()
	en.english = true
	var seen := {}
	var letters := RegEx.create_from_string("^[a-z]+$")
	check(en.words.size() == ko.words.size(), "same pool size")
	for i in ko.words.size():
		var word := en.words[i]
		check(not seen.has(word) and letters.search(word) != null, "unique English word " + word)
		check(word.length() == Battle.strokes(ko.words[i]), "matching keystrokes " + word)
		seen[word] = true
	ko.rng.seed = 1951
	en.rng.seed = 1951
	ko.reset(2)
	en.reset(2)
	en.order = ko.order.duplicate()
	for stage in range(1,10):
		ko.enter(stage)
		en.enter(stage)
		for step in 600:
			ko.advance(0.1)
			en.advance(0.1)
			check(ko.budget == en.budget and ko.drops.size() == en.drops.size(), "same stage pacing")
			for drop in en.drops:
				var original: String = drop.word.reverse() if drop.reversed else drop.word
				check(seen.has(original) and drop.cost == drop.word.length(), "English drop cost")
			ko.drops.clear()
			en.drops.clear()
	en.enter(1)
	en.advance(2)
	var target := en.spawn(en.WRAPPED,true)
	check(en.submit(target.word.to_upper()), "case insensitive reversed English word")
	check(en.current_speed() == target.cost * 30 and en.score == target.cost, "English speed and points")

func run():
	check_english_words()
	var stats := Battle.new()
	stats.reset(2)
	stats.boss=9
	stats.next_spell=INF
	stats.budget=-500
	check(not stats.submit("") and stats.attempts==0 and stats.accuracy_text()=="-","no submissions")
	stats.advance(2)
	stats.spawn(stats.WRAPPED).word="과일"
	stats.submit("과일")
	check(stats.current_speed()==180 and stats.average_speed()==180,"initial speed")
	stats.advance(3)
	stats.spawn(stats.WRAPPED).word="값"
	stats.submit("값")
	stats.submit("가")
	check(stats.current_speed()==144 and stats.average_speed()==144,"submitted keystrokes")
	check(stats.accuracy_text()=="66.7%" and stats.max_combo==2 and stats.combo==0,"wrong answer")
	stats.advance(8)
	check(stats.current_speed()==36 and stats.average_speed()==55,"rolling window")
	stats.advance(3)
	check(stats.current_speed()==0 and stats.average_speed()==45,"idle")
	stats.spawn(stats.WRAPPED).y=stats.LIMIT
	stats.advance(0.1)
	check(stats.attempts==3 and stats.max_combo==2,"miss retains best combo")
	stats.enter(2)
	check(stats.current_speed()==0 and stats.average_speed()==0 and stats.max_combo==0 and stats.attempts==0 and stats.correct==0,"fresh stage")
	var g := Battle.new()
	g.rng.seed = 1951
	g.reset(1)
	check(g.hearts==5 and g.hp==5,"initial hp")
	check(g.strokes("과일")==6 and g.strokes("값")==4,"strokes")
	g.boss=9
	g.next_spell=INF
	g.advance(0.05)
	var d := g.drops.front() as Battle.Drop
	g.ice()
	g.advance(1.0)
	check(absf(d.y-36)<0.01,"ice")
	g.ice()
	check(g.cooldown<19.1,"cooldown")
	g.advance(6.0)
	check(g.freeze==0 and g.cooldown>0,"thaw")
	g.advance(4.0)
	check(g.hearts==5,"frozen delay")
	g.advance(2.2)
	check(g.hearts==4,"damage")
	g.submit(g.spawn(g.HEAL).word)
	g.submit(g.spawn(g.HEAL).word)
	check(g.hearts==5,"heal cap")
	g.reset(2)
	var fire := 0
	var heal := 0
	for i in 10000:
		g.drops.clear()
		var r := g.spawn()
		fire += int(r.kind==g.FIRE)
		heal += int(r.kind==g.HEAL)
	check(abs(fire-500)<80 and abs(heal-250)<65,"rates")
	g.spawn()
	g.submit(g.spawn(g.FIRE).word)
	check(g.drops.is_empty(),"flame")
	g.reset(2)
	g.boss=1
	g.stage=8
	g.spawn(g.ATTACK)
	g.spawn(g.ATTACK)
	g.spawn(g.WRAPPED)
	var flame := g.spawn(g.FIRE)
	flame.word="불꽃"
	g.submit("불꽃")
	check(g.hp==3 and g.drops.is_empty(),"two attacks from fire, wrapped ignored")
	check(g.score==2 and g.combo==1,"fire only counts typed word")
	check(g.attempts==1 and g.correct==1 and g.max_combo==1 and g.total_strokes==g.strokes("불꽃"),"fire stats")
	g.spawn(g.HEAL).word="나무꾼"
	g.submit("나무꾼")
	check(g.score==8 and g.combo==2,"combo times length")
	check(not g.submit("오답") and g.combo==0,"wrong input breaks combo")
	g.spawn(g.HEAL).word="하늘"
	g.submit("하늘")
	check(g.score==10 and g.combo==1,"restart combo")
	g.spawn(g.WRAPPED).y=g.LIMIT
	g.advance(0.01)
	check(g.combo==0,"miss breaks combo")
	for enemy in [2,7]:
		g.boss=enemy
		var blocks := 0
		for trial in 1000:
			g.hp=5
			g.spawn(g.ATTACK)
			g.submit(g.spawn(g.FIRE).word)
			blocks += int(g.hp==5)
		check(blocks>145 and blocks<255,"fire uses boss defense")
	g.reset()
	check(g.hearts==7,"rhino")
	g.boss=3
	var sealed := 0
	for i in 1000:
		g.drops.clear()
		sealed += int(g.spawn(g.ATTACK).kind==g.WRAPPED)
	check(sealed>150 and sealed<250,"bandages")
	for enemy in [2,7]:
		g.boss=enemy
		var blocked := 0
		for i in 1000:
			g.hp=5
			g.submit(g.spawn(g.ATTACK).word)
			blocked += int(g.hp==5)
		check(blocked>145 and blocked<255,"block")
	for enemy in [1,4,5,6,7,8]:
		g.reset()
		g.boss=enemy
		g.next_spell=g.spell_period()
		var t := 20.0 if enemy==8 else g.spell_period()
		for j in int(t*10):
			g.drops.clear()
			g.advance(0.1)
		if enemy in [1,4,7]:
			check(g.drops.any(func(x): return x.kind==g.FAST),"fast")
		if enemy in [6,8]:
			check(g.drops.any(func(x): return x.reversed),"reverse")
		if enemy==5:
			check(g.heavy>4.9,"heavy")
	g.reset()
	for stage in range(1,10):
		g.enter(stage)
		var expected := 200 if stage<=3 else (300 if stage<=6 else 400)
		check(g.SPEEDS[stage-1]==expected,"stage %d base speed" % stage)
		check(g.boss in [[1,2,3],[4,5,6],[7,8,9]][floori((stage-1)/3.0)],"order")
		check(g.hp==(10 if stage==9 else 5),"hp")
		var cost := 0
		var attacks := 0
		for i in 600:
			g.advance(0.1)
			var attack_due := (i+1)%100==0
			var has_attack := g.drops.any(func(x): return x.kind in [g.WRAPPED,g.ATTACK])
			check(has_attack==attack_due,"attack every 10 seconds on stage %d" % stage)
			for word in g.drops:
				cost += word.cost
				attacks += int(word.kind in [g.WRAPPED,g.ATTACK])
				check(word.word.length()<=7,"length")
			g.drops.clear()
		check(attacks==6,"six attack opportunities per minute")
		print(stage," ",g.boss," strokes ",cost," target ",g.SPEEDS[stage-1])
		var target: float = expected * (63.0/60.0 if g.boss==5 else 1.0)
		check(absf(cost+g.budget-target)<1.0,"pacing")
		for i in 40:
			if g.hp==0:
				break
			var red := g.spawn(g.ATTACK)
			check(g.submit(red.word),"answer")
		check(g.hp==0,"clear")
	var ui = load("res://main.tscn").instantiate()
	ui.keep_records=false
	root.add_child(ui)
	await process_frame
	check(ui.mode==ui.Mode.MENU and ui.music.playing,"main menu music")
	var language_key := InputEventKey.new()
	language_key.keycode = KEY_RIGHT
	ui.best = 987
	ui._key(language_key)
	check(ui.game.english and ui.best==0 and ui.answer.placeholder_text=="Type a word", "English menu")
	for group in [ui.MENU_LABELS,ui.PAUSE_LABELS,Battle.HERO,Battle.TITLE,Battle.SKILLS,Battle.BOSS,Battle.ALIAS,Battle.SPELL,Battle.INFO]:
		for label in group:
			check(label=="" or ui._t(label)!=label, "English translation: "+label)
	ui.menu_index = 0
	ui._resume()
	ui._resume()
	ui._resume()
	var longest := ""
	for word in ui.game.words:
		if word.length() > longest.length():
			longest = word
	var drop_en = ui.game.spawn(Battle.WRAPPED)
	drop_en.word = longest
	for c in longest:
		var letter := InputEventKey.new()
		letter.keycode = c.to_upper().unicode_at(0)
		letter.unicode = c.unicode_at(0)
		letter.pressed = true
		root.push_input(letter)
		await process_frame
	check(ui.answer.text==longest and ui.latin_keys.is_empty(), "English bypasses Hangul composition")
	check(ui.answer.get_scroll_offset()==0, "longest English input stays visible")
	ui._submit()
	check(ui.game.score==longest.length() and ui.game.correct==1, "longest English input")
	ui._pause()
	ui._pause_action(3)
	language_key.keycode = KEY_LEFT
	ui._key(language_key)
	check(not ui.game.english and ui.best==987 and ui.answer.max_length==7, "restore Korean settings")
	ui._choose_language(true)
	check(ui.best==longest.length(), "separate English record")
	ui._finish_reset(true)
	ui._choose_language(false)
	check(ui.best==987 and ui.record.get_value("game","best_en")==0, "reset only selected record")
	var theme = ui.music.stream
	check(theme.loop_mode==AudioStreamWAV.LOOP_FORWARD and theme.loop_end>0,"looping menu")
	for page in [1,3]:
		ui.menu_index=page
		ui._resume()
		check(ui.mode==(ui.Mode.RULES if page==1 else ui.Mode.CREDITS),"info page")
		ui._resume()
	ui.menu_index=2
	ui._resume()
	await process_frame
	check(ui.mode==ui.Mode.SETTINGS and ui.music.playing,"settings")
	ui.best=12345
	ui._settings_click(ui._reset_button().get_center())
	check(ui.reset_prompt and not ui.reset_selected,"safe reset default")
	ui._settings_click(ui._reset_choice(0).get_center())
	check(ui.best==12345 and not ui.reset_prompt,"cancel reset")
	ui._settings_click(ui._reset_button().get_center())
	ui._settings_click(ui._reset_choice(1).get_center())
	check(ui.best==0 and not ui.reset_prompt and ui.record.get_value("game","best")==0,"clear best")
	for cue in ["curse","break","heal"]:
		check(ui.sounds[cue].stream!=null and ui.sounds[cue].bus=="Effects","sound "+cue)
	var cues := []
	g.effect.connect(func(sound,message): cues.append(sound))
	g.reset()
	g.boss=5
	g.next_spell=0.05
	g.budget=-200
	g.advance(0.05)
	check(cues==["curse"],"heavy cast sound")
	var start_budget := g.budget
	g.advance(5)
	check(is_equal_approx(g.budget-start_budget,200.0/60*5*1.3),"five seconds at 130 percent")
	cues.clear()
	g.hearts-=1
	g.submit(g.spawn(g.HEAL).word)
	g.submit(g.spawn(g.HEAL).word)
	g.submit("오답")
	g.submit("오답")
	check(cues==["heal","word","break"],"actual recovery and single streak break")
	var bg := AudioServer.get_bus_index(ui.music.bus)
	var fx := AudioServer.get_bus_index(ui.sounds.hit.bus)
	check(bg!=fx and fx==AudioServer.get_bus_index(ui.sounds.word.bus),"independent buses")
	ui._settings_click(ui._slider(0).get_center())
	ui._end_drag()
	check(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(bg)),0.5),"music slider")
	ui._settings_click(ui._slider(1).position)
	ui._end_drag()
	check(AudioServer.is_bus_mute(fx) and not AudioServer.is_bus_mute(bg),"effects mute")
	var key := InputEventKey.new()
	key.keycode = KEY_RIGHT
	ui._key(key)
	check(ui.levels==[50,5] and not AudioServer.is_bus_mute(fx),"keyboard adjustment")
	key.keycode = KEY_ESCAPE
	ui._key(key)
	check(ui.mode==ui.Mode.MENU,"back from settings")
	ui.menu_index=0
	ui._resume()
	check(ui.mode==ui.Mode.SELECT and ui.music.stream==theme and ui.music.playing,"select music")
	ui._resume()
	for stage in range(1,10):
		check(ui.mode==ui.Mode.INTRO and ui.game.stage==stage,"intro")
		ui._resume()
		check(ui.music.playing and ui.answer.has_focus(),"bgm")
		var previous_notice: String = ui.notice
		var previous_time: float = ui.notice_time
		ui.game.submit(ui.game.spawn(g.HEAL).word)
		check(ui.hero_notice=="최대 체력" and ui.hero_notice_time>0 and ui.notice==previous_notice and ui.notice_time==previous_time,"heal on right")
		ui._pause()
		check(ui.music.stream_paused,"pause")
		var elapsed: float = ui.game.elapsed
		var track = ui.music.stream
		var score: int = ui.game.score
		var drop = ui.game.spawn(g.WRAPPED)
		drop.y=287
		ui.answer.text="입력"
		key.keycode=KEY_DOWN
		ui._key(key)
		key.keycode=KEY_ENTER
		ui._key(key)
		await process_frame
		check(ui.mode==ui.Mode.PAUSE_SETTINGS and ui.music.stream_paused,"open paused settings")
		ui._process(22.0)
		check(ui.game.elapsed==elapsed and drop.y==287 and ui.game.score==score,"battle frozen")
		ui._settings_click(ui._slider(1).get_center())
		ui._end_drag()
		key.keycode=KEY_ESCAPE
		if stage%2==1:
			ui._key(key)
		else:
			ui._settings_click(ui.primary_area.get_center())
		check(ui.mode==ui.Mode.PAUSED and ui.music.stream_paused,"back to pause")
		ui._key(key)
		check(ui.mode==ui.Mode.PLAY and ui.music.stream==track and not ui.music.stream_paused,"same battle music")
		check(ui.answer.text=="입력" and ui.answer.has_focus() and ui.levels[1]==50,"input and settings retained")
		for i in 50:
			if ui.game.hp==0:
				break
			ui.answer.text=ui.game.spawn(g.ATTACK).word
			ui._submit()
		check(ui.mode==ui.Mode.CLEAR,"victory")
		check(ui.game.attempts==ui.game.max_combo and ui.game.accuracy_text()=="100.0%","clear stats")
		ui._resume()
	check(ui.mode==ui.Mode.SELECT,"final")
	ui._resume()
	ui._resume()
	ui._pause()
	ui._pause_action(ui._pause_at(ui._pause_row(3).get_center()))
	check(ui.mode==ui.Mode.MENU and ui.music.stream==theme and not ui.music.stream_paused,"return to main menu")
	ui._resume()
	ui._resume()
	ui._resume()
	ui.game.hearts=1
	ui.game.spawn(g.WRAPPED).y=g.LIMIT-1
	ui.answer.text="입력"
	ui._process(0.05)
	check(ui.mode==ui.Mode.OVER,"death")
	check(ui.game.average_speed()==0 and ui.game.max_combo==0 and ui.game.attempts==0,"empty game over")
	key.keycode=KEY_ENTER
	ui._key(key)
	check(ui.mode==ui.Mode.OVER,"late Enter must not skip game over")
	ui._resume()
	check(ui.mode==ui.Mode.OVER,"late button action must not skip game over")
	ui._process(0.45)
	key.keycode=KEY_SPACE
	ui._key(key)
	check(ui.mode==ui.Mode.OVER,"late Space must not skip game over")
	ui._process(1.1)
	key.echo=true
	ui._key(key)
	check(ui.mode==ui.Mode.OVER,"held key must not dismiss results")
	key.echo=false
	ui._key(key)
	check(ui.mode==ui.Mode.SELECT,"fresh key dismisses results")
	ui.queue_free()
	await create_timer(0.35).timeout
	print("Failures: ",failures)
	quit(1 if failures else 0)
