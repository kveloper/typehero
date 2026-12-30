extends Control

const RoundState := preload("res://round.gd")
const English := preload("res://english.gd")
const FACE := preload("res://assets/LevelUp-Bold.ttf")
const HEART := preload("res://heart.svg")
const BLUE := Color("#287af5")
const CORAL := Color("#ff657c")
const DIM := Color("#dadbea")
const INK := Color("#182039")
const WHITE := Color.WHITE
const WIDTH := 450.0

enum Mode { MENU, RULES, SETTINGS, CREDITS, SELECT, INTRO, PLAY, PAUSED, PAUSE_SETTINGS, HELP, OVER, CLEAR }

class Burst:
	var drop: RoundState.Drop
	var value: int
	var age := 0.0
	func _init(source: RoundState.Drop, points: int):
		drop = source
		value = points

@onready var answer: LineEdit = $Answer
@onready var glass: Array[Control] = [$EnemyGlass, $HeroGlass]
var game := RoundState.new()
const MENU_MODES := [Mode.MENU, Mode.RULES, Mode.SETTINGS, Mode.CREDITS, Mode.SELECT]
const MENU_LABELS := ["게임 시작","게임 규칙","설정","제작자 정보","나가기"]
# A web game cannot close its browser tab.
var menu_count := MENU_LABELS.size() - (1 if OS.has_feature("web") else 0)
const PAUSE_LABELS := ["계속하기","설정","영웅 선택으로","메인 화면으로 돌아가기"]
var pause_index := 0
var levels: Array[int] = [100,100]
var fullscreen := false
var setting_row := 0
var save_error := false
var reset_prompt := false
var reset_selected := false
var reset_message := ""
var mode := Mode.MENU
var game_over_lock := 0.0
var menu_index := 0
var back_area: Rect2
var hero_notice := ""
var hero_notice_time := 0.0
var best := 0
var clock := 0.0
var bursts: Array[Burst] = []
var error_time := 0.0
var damage_time := 0.0
var notice := ""
var notice_time := 0.0
var center: Vector2
var left: float
var compact: bool
var pause_area: Rect2
var help_area: Rect2
var send_area: Rect2
var primary_area: Rect2
var styles := {}

func layout() -> void:
	center = size * 0.5
	left = center.x - WIDTH * 0.5
	compact = left < 284
	for i in 2:
		var rect := _portrait_rect(i)
		glass[i].position = rect.position
		glass[i].size = rect.size
		glass[i].visible = not compact and mode not in MENU_MODES
	var margin := clampf(left * 0.09, 22, 52)
	var button_y := 18.0
	var right := center.x + 214.0 if compact else size.x - 22.0
	pause_area = Rect2(right - 50, button_y, 50, 50)
	help_area = Rect2(right - 112, button_y, 50, 50)
	send_area = Rect2(center.x + 142, 814, 48, 44)
	answer.position = Vector2(center.x - 135, 809)
	answer.size = Vector2(270, 54)
	primary_area = Rect2(center.x - 164, center.y + 20, 328, 54)


const GOLD := Color("#ffdb8c")
const PANEL := Color("#10121de8")
const EDGE := Color("#cda76f")
var chosen := 0
var shake := 0.0
var strike := 0.0
var textures := {}
var cards: Array[Rect2] = []
var word_y := {}
var shade := GradientTexture2D.new()

func _init() -> void:
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(0,0,0,0),Color(0.025,0.01,0.04,0.32)])
	ramp.offsets = PackedFloat32Array([0.38,0.94])
	shade.gradient = ramp
	shade.fill = GradientTexture2D.FILL_RADIAL
	shade.fill_from = Vector2(0.5,0.5)
	shade.fill_to = Vector2(1,1)
	shade.width = 512
	shade.height = 512

func art(id: String) -> Texture2D:
	if not textures.has(id):
		textures[id] = load("res://assets/" + id + ".png")
	return textures[id]

func _draw() -> void:
	if not is_node_ready():
		return
	var mouse := get_local_mouse_position()
	if mode in MENU_MODES and mode != Mode.SELECT:
		_menu_screen()
		var on_button := _menu_at(mouse) >= 0 if mode == Mode.MENU else primary_area.has_point(mouse)
		if mode == Mode.MENU:
			on_button = on_button or _language_at(mouse) >= 0
		if mode == Mode.SETTINGS:
			on_button = _setting_at(mouse) >= 0
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if on_button else CURSOR_ARROW
		return
	var playing := mode == Mode.PLAY
	var hover := primary_area.has_point(mouse)
	if mode == Mode.OVER and game_over_lock > 0:
		hover = false
	if playing:
		hover = send_area.has_point(mouse) or help_area.has_point(mouse) or pause_area.has_point(mouse)
	elif mode == Mode.PAUSED:
		hover = _pause_at(mouse) >= 0
	elif mode == Mode.PAUSE_SETTINGS:
		hover = _setting_at(mouse) >= 0
	if mode == Mode.SELECT:
		_select_screen()
		hover = hover or back_area.has_point(mouse)
		for area in cards:
			hover = hover or area.has_point(mouse)
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if hover else CURSOR_ARROW
	if mode == Mode.SELECT:
		return
	_fighters()
	draw_texture_rect(shade,Rect2(Vector2.ZERO,size),false)
	if not compact:
		for i in 2:
			_frame(_portrait_rect(i), CORAL if i == 0 else Color("#73dfff"))
	draw_rect(Rect2(left,0,WIDTH,900),Color(0,0,0,0.30))
	if game.freeze>0:
		draw_rect(Rect2(left,0,WIDTH,900),Color(0.25,0.83,1,0.18))
		for x in [left+4,left+WIDTH-4]:
			draw_line(Vector2(x,0),Vector2(x,900),Color("#a4f5ff"),6)
	for x in [left,left+WIDTH]:
		draw_line(Vector2(x,0),Vector2(x,900),Color(EDGE,0.7),2)
	_rain()
	_water()
	# Reserve vertical space from the ground upward when a fast word overtakes another.
	var ordered := game.drops.duplicate()
	ordered.sort_custom(func(a,b): return a.y > b.y)
	var ceiling := [RoundState.LIMIT,RoundState.LIMIT]
	word_y.clear()
	for d in ordered:
		var side := int(d.x > 0.5)
		var y := minf(_lane_y(d.y),ceiling[side])
		word_y[d] = y
		ceiling[side] = y - 55
		_word(d)
	for burst in bursts:
		_effect(burst)
	_input_box()
	_hud()
	_tools()
	if hero_notice_time > 0:
		var pos := Vector2(center.x+104,123) if compact else Vector2(size.x-left/2,608)
		_box(Rect2(pos-Vector2(100,23),Vector2(200,46)),PANEL,12,EDGE)
		_text(hero_notice,pos,22,Color("#9bf7b8") if hero_notice.begins_with("체력") or hero_notice == "최대 체력" else GOLD)
	if notice_time > 0:
		var p := Vector2(center.x,742) if compact else Vector2(left/2,660)
		_box(Rect2(p-Vector2(120,23),Vector2(240,46)),PANEL,12,EDGE)
		_text(notice,p,22,GOLD)
	if not playing:
		_dialog()

func _box(rect: Rect2, color: Color, radius: int, rim := Color.TRANSPARENT, shadow := 0) -> void:
	var id := Vector3i(radius, 0 if rim.a == 0 else 1, shadow)
	if not styles.has(id):
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(radius)
		style.corner_detail = 12
		style.set_border_width_all(id.y)
		style.shadow_size = shadow
		style.shadow_offset = Vector2(0, shadow * 0.44)
		style.shadow_color = Color(0.04,0.03,0.16,0.28)
		styles[id] = style
	var style: StyleBoxFlat = styles[id]
	style.bg_color = color
	style.border_color = rim
	draw_style_box(style, rect)

func _t(value: String) -> String:
	return English.TEXT.get(value, value) if game.english else value

# Static labels are translated here. Translate format strings before inserting values.
func _text(value: String, at: Vector2, px: int, color := WHITE, align := HORIZONTAL_ALIGNMENT_CENTER, max_width := 0.0) -> void:
	value = _t(value)
	var width := FACE.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if max_width > 0 and width > max_width:
		px = maxi(1, floori(px * max_width / width))
		width = FACE.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		at.x -= width * 0.5
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		at.x -= width
	at.y += (FACE.get_ascent(px) - FACE.get_descent(px)) * 0.5
	draw_string(FACE, at.round(), value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)

func _number(value: int) -> String:
	var s := str(value)
	for index in range(s.length() - 3, 0, -3):
		s = s.insert(index, ",")
	return s

func _star(at: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 8:
		points.append(at + Vector2.UP.rotated(i * PI / 4) * radius * (1.0 if i % 2 == 0 else 0.32))
	draw_colored_polygon(points, color)

func _rain() -> void:
	for i in 46:
		var x := left + 7 + fposmod(i * 193.7, WIDTH - 14)
		var y := fposmod(clock * (114 + i % 5 * 25) + i * 351.2, 831) - 34
		var a := 0.06 + (i % 4) * 0.033
		draw_line(Vector2(x,y - 15 - i % 18), Vector2(x,y), Color(0.8,0.91,1,a), 1.6, true)
		if i % 3 == 1:
			draw_circle(Vector2(x,y), 1.4, Color(1,1,1,a * 1.7), true, -1, true)

func _water() -> void:
	var danger := damage_time > 0
	var color := CORAL if danger else Color("#91e9ff")
	for j in 2:
		var line := PackedVector2Array()
		for i in range(0,451,3):
			var y := RoundState.GROUND + sin(i * 0.036 + clock * 1.6 + j * PI) * 3.0 + sin(i * 0.059 - clock) * 1.5
			line.append(Vector2(left + i, y))
		draw_polyline(line, Color(color, 0.14), 8, true)
		draw_polyline(line, Color(color, 0.96 if j == 0 else 0.56), 2, true)
		line.append(Vector2(left+WIDTH,size.y))
		line.append(Vector2(left,size.y))
		draw_colored_polygon(line, Color(color, 0.07))
	for i in 10:
		var p := Vector2(left + 17 + i * 46, RoundState.GROUND - 4 - sin(i * 7.4 + clock) * 5)
		_star(p, 3.0 + 2.0 * sin(i + clock * 2), WHITE)


func _lane_y(y: float) -> float:
	# Keep the same travel time while leaving the compact stats bar clear.
	return lerpf(152.0 if compact else 36.0,RoundState.LIMIT,y/RoundState.LIMIT)

func _drop_pos(d: RoundState.Drop) -> Vector2:
	return Vector2(left + d.x * WIDTH,word_y.get(d,_lane_y(d.y)))

func _word_width(d: RoundState.Drop) -> float:
	return minf(212,maxf(86,FACE.get_string_size(d.word,0,-1,26).x+42))

func _word(d: RoundState.Drop) -> void:
	var pos := _drop_pos(d)
	var w := _word_width(d)
	var rect := Rect2(pos-Vector2(w/2,24),Vector2(w,48))
	var colors := ["#191827eb","#cb2133","#09824c","#dc590c","#6b31a3","#665b53"]
	var edges := ["#c6bca9","#ff9191","#8bffc5","#ffdf79","#d9aaff","#d9cfc3"]
	var edge := Color(edges[d.kind])
	if d.kind != game.NORMAL:
		_box(rect.grow(5),Color(edge,0.25),26)
	_box(rect,Color(colors[d.kind]),22,edge,6)
	var font_size := 26
	while FACE.get_string_size(d.word,0,-1,font_size).x > w-26:
		font_size -= 1
	_text(d.word,pos,font_size)
	if d.kind != game.NORMAL or d.reversed:
		var badge: String = ["역","검","+","화","속","봉"][d.kind]
		var p := rect.position+Vector2(9,4)
		draw_circle(p,13,edge)
		_text(badge,p,15,INK)

func _effect(burst: Burst) -> void:
	var pos := _drop_pos(burst.drop)
	var t := burst.age / 0.65
	var a := 1.0 - t
	var color := Color.ORANGE if burst.value == 0 or burst.drop.kind == game.FIRE else (Color("#409aff") if burst.value > 0 else CORAL)
	var spread := sqrt(t)
	var w := _word_width(burst.drop)
	for j in range(5,0,-1):
		var r := 18.0 + j * 6 + spread * 14
		_box(Rect2(pos.x - w/2 - r/2, pos.y - r, w + r, r*2), Color(color, a*a*0.42), int(r))
	if burst.value >= 0 and t < 0.58:
		_text(burst.drop.word, pos, 23, Color(WHITE, 1.0 - t / 0.58), HORIZONTAL_ALIGNMENT_CENTER, w-10)
	for i in 12:
		var at := pos + Vector2.RIGHT.rotated(i * TAU / 12) * Vector2(w * 0.65 + 16, 62) * spread
		_star(at, (7 if i % 2 else 4) * a, Color(WHITE if i % 3 else color, a))
	if burst.value != 0:
		var label := "+" + _number(burst.value) if burst.value > 0 else "-1"
		var at := pos + Vector2(0, -28 - 36 * t)
		draw_string_outline(FACE, (at + Vector2(-FACE.get_string_size(label,0,-1,23).x / 2, 8)).round(), label, HORIZONTAL_ALIGNMENT_LEFT,-1,23,6,Color(INK,a*0.8))
		_text(label, at, 23, Color(WHITE if burst.value > 0 else CORAL, a))

func _input_box() -> void:
	var rect := Rect2(center.x - 200, 804, 400, 64)
	if error_time > 0:
		_box(rect.grow(4), CORAL, 22)
	_box(rect, WHITE, 18, Color.TRANSPARENT, 12)
	var icon := Vector2(center.x - 165,836)
	var tint := Color("#66738b")
	draw_rect(Rect2(icon - Vector2(14,10), Vector2(28,20)),tint,false,2.2,true)
	for row in 2:
		for i in 5:
			draw_circle(icon + Vector2((i-2)*4.8,-5+row*5),1.25,tint,true,-1,true)
	draw_line(icon + Vector2(-6,5),icon + Vector2(6,5),tint,2.3,true)
	var hovered := send_area.has_point(get_local_mouse_position())
	_box(send_area, BLUE.lightened(0.13) if hovered else BLUE, 12)
	var p := send_area.get_center()
	draw_polyline(PackedVector2Array([p+Vector2(10,-8),p+Vector2(10,3),p+Vector2(-9,3)]),WHITE,3,true)
	draw_polyline(PackedVector2Array([p+Vector2(-3,-4),p+Vector2(-10,3),p+Vector2(-3,10)]),WHITE,3,true)

func _tools() -> void:
	for area: Rect2 in [help_area, pause_area]:
		var hover := area.has_point(get_local_mouse_position())
		_box(area, Color(0.10,0.11,0.21,0.78 if hover else 0.5),25,Color(1,1,1,0.36),5)
	_text("?", help_area.get_center(), 28)
	for x in [-6,6]:
		_box(Rect2(pause_area.get_center() + Vector2(x-3,-10),Vector2(6,20)),WHITE,2)

func _portrait_rect(side: int) -> Rect2:
	var w := clampf(left-48, 1, 410)
	var cx := size.x-left/2 if side else left/2
	return Rect2(cx-w/2,140,w,578)

func _frame(rect: Rect2, jewel: Color) -> void:
	var bronze := Color("#94643b")
	var dark := Color("#211923")
	draw_rect(rect,dark,false,13,true)
	draw_rect(rect.grow(5),bronze,false,2,true)
	draw_rect(rect,GOLD,false,2.5,true)
	draw_rect(rect.grow(-6),Color(EDGE,0.82),false,1.4,true)
	for sx in [-1,1]:
		for sy in [-1,1]:
			var corner := rect.get_center() + rect.size * Vector2(sx,sy) * 0.5
			var h := Vector2(-sx,0)
			var v := Vector2(0,-sy)
			var cap := PackedVector2Array([corner-h*6-v*6,corner+h*44-v*6,corner+h*21+v*5,corner+h*5+v*21,corner+v*44-h*6])
			draw_colored_polygon(cap,dark)
			cap.append(cap[0])
			draw_polyline(cap,GOLD,2,true)
			_star(corner+(h+v)*6,7,EDGE)
	var crown := Vector2(rect.get_center().x,rect.position.y)
	for sx in [-1,1]:
		var wing := PackedVector2Array([crown+Vector2(0,-7),crown+Vector2(73*sx,-7),crown+Vector2(28*sx,3),crown+Vector2(0,12)])
		draw_colored_polygon(wing,bronze)
		draw_polyline(wing,GOLD,1.8,true)
	for r in [20,14,10]:
		var gem := PackedVector2Array([crown+Vector2.UP*r,crown+Vector2.RIGHT*r,crown+Vector2.DOWN*r,crown+Vector2.LEFT*r])
		draw_colored_polygon(gem,dark if r==20 else jewel.darkened(0.45 if r==14 else 0))
		gem.append(gem[0])
		draw_polyline(gem,GOLD if r==20 else EDGE,1.6,true)
	_star(crown-Vector2(2,3),4,WHITE)

func _fighters() -> void:
	if compact:
		return
	for i in 2:
		var tex := art(game.ART[game.hero] if i else "boss%d" % game.boss)
		var ratio := float(game.hearts)/game.max_hearts if i else float(game.hp)/game.max_hp
		var frame := _portrait_rect(i)
		var w := maxf(frame.size.x,310)
		var dx := sin(clock*2.1+i)*2.0
		var shift := -strike*90 if i else -strike*42
		if i and damage_time > 0:
			shift += damage_time * 58
		var x := frame.get_center().x - w/2 + shift
		var rect := Rect2(x,frame.position.y+10+dx,w,w*2)
		var tint := WHITE.lerp(Color("#ff2929"),(1-ratio)*0.84)
		if (damage_time > 0.27 and i) or (strike > 0.23 and not i):
			tint = Color("#ff6565")
		var visible_part := rect.intersection(frame)
		var scale_uv := tex.get_size()/rect.size
		var src := Rect2((visible_part.position-rect.position)*scale_uv,visible_part.size*scale_uv)
		draw_texture_rect_region(tex,visible_part,src,tint)
		if strike > 0.05 and not i:
			var p := frame.get_center()
			var v := Vector2(frame.size.x*0.44,-w*0.36)
			draw_line(p-v,p+v,Color(1,0.33,0.1,strike*2),32,true)
			draw_line(p-v,p+v,Color(1,1,0.8,strike*3),6,true)

func _hud() -> void:
	if compact:
		_box(Rect2(left,0,450,116),PANEL,0)
		for i in 2:
			var p := Vector2(left+8,6+37*i)
			var id: String = game.ART[game.hero] if i else "boss%d" % game.boss
			draw_texture_rect(art(id+"_portrait"),Rect2(p,Vector2(34,34)),false)
			draw_rect(Rect2(p,Vector2(34,34)),EDGE,false,1.5,true)
			var label := "%s  %d" % [_t(game.HERO[game.hero]),game.hearts] if i else "%s  %d" % [_t(game.BOSS[game.boss]),game.hp]
			_text(label,p+Vector2(42,16),18,WHITE if i else CORAL,HORIZONTAL_ALIGNMENT_LEFT,125)
		_text(_t("공격 %d초") % ceili(game.next_attack-game.elapsed),Vector2(center.x+19,24),18,GOLD)
		_text(_t("%d점") % game.score,Vector2(center.x+19,60),17)
		draw_line(Vector2(left+12,82),Vector2(left+438,82),Color(EDGE,0.5))
		_text(_t("현재 타수  %d타") % game.current_speed(),Vector2(center.x-106,99),17,GOLD)
		_text(_t("정확도  %s") % game.accuracy_text(),Vector2(center.x+106,99),17,GOLD)
		return
	for i in 2:
		var w := _portrait_rect(i).size.x + 12
		var cx := size.x-left/2 if i else left/2
		var n := game.max_hearts if i else game.max_hp
		var health := game.hearts if i else game.hp
		var panel := Rect2(cx-w/2,712,w,161)
		_box(panel,PANEL,14,Color(EDGE,0.7),10)
		var title: String = game.TITLE[game.hero] if i else game.ALIAS[game.boss]
		var who: String = game.HERO[game.hero] if i else game.BOSS[game.boss]
		_text(title,Vector2(cx,737),17,GOLD,HORIZONTAL_ALIGNMENT_CENTER,w-14)
		_text(who,Vector2(cx,768),30)
		var step := minf(32,(w-24)/n)
		for j in n:
			var point := Vector2(cx + (j-n*0.5)*step+2,790)
			draw_texture_rect(HEART,Rect2(point,Vector2(step-4,step-4)),false,CORAL if j<health else Color(1,1,1,0.18))
		var line: String = _t("공격 단어까지  %d초") % ceili(game.next_attack-game.elapsed)
		if i:
			line = ["최대 체력 +2","Ctrl  빙결 준비","불타는 단어  5%"][game.hero]
			if game.cooldown>0:
				line = _t("빙결  %d초") % ceili(game.freeze) if game.freeze>0 else _t("재사용  %d초") % ceili(game.cooldown)
		elif game.heavy>0:
			line = _t("무거운 일격  %d초") % ceili(game.heavy)
		_text(line,Vector2(cx,845),19,GOLD)
	_box(Rect2(19,18,244,93),PANEL,13,Color(EDGE,0.6))
	_text(_t("스테이지 %d    목표 %d타") % [game.stage,game.SPEEDS[game.stage-1]],Vector2(141,42),19,GOLD)
	_text(_t("%s점") % _number(game.score),Vector2(141,81),28)
	var width := minf(294,left-160)
	var panel_x := help_area.position.x-12-width
	_box(Rect2(panel_x,18,width,93),PANEL,13,Color(EDGE,0.6))
	var values := [_t("%d타") % game.current_speed(),game.accuracy_text()]
	for i in 2:
		var label := "현재 타수" if i==0 else "정확도"
		if width>=226:
			var cx := panel_x+width*(0.25+0.5*i)
			_text(label,Vector2(cx,43),18,GOLD)
			_text(values[i],Vector2(cx,80),25)
		else:
			var y := 43+42*i
			var short_label := "타수" if i==0 else ("Acc." if game.english else label)
			var short_value: String = str(game.current_speed()) if i==0 and game.english else values[i]
			_text(short_label,Vector2(panel_x+9,y),15,GOLD,HORIZONTAL_ALIGNMENT_LEFT)
			_text(short_value,Vector2(panel_x+width-9,y),16,WHITE,HORIZONTAL_ALIGNMENT_RIGHT)
	if width>=226:
		draw_line(Vector2(panel_x+width/2,36),Vector2(panel_x+width/2,93),Color(EDGE,0.5))
	if game.combo >= 2:
		_box(Rect2(size.x-left/2-95,647,190,46),PANEL,16)
		_text(_t("%d 연속 정답") % game.combo,Vector2(size.x-left/2,670),22,GOLD)

func _language_button(i: int) -> Rect2:
	return Rect2(size.x-232+108*i,16,104,42)

func _language_at(point: Vector2) -> int:
	for i in 2:
		if _language_button(i).has_point(point):
			return i
	return -1

func _menu_row(i: int) -> Rect2:
	return Rect2(center.x-171,350+(MENU_LABELS.size()-menu_count)*41+i*82,342,64)

func _menu_at(point: Vector2) -> int:
	for i in menu_count:
		if _menu_row(i).has_point(point):
			return i
	return -1

func _menu_screen() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.015,0.025,0.065,0.39))
	var w := minf(470,center.x-185)
	if w >= 195:
		for i in 2:
			var x := size.x-w if i else 0.0
			var tex := art("warrior" if i else "boss_mainscreen")
			var h := maxf(720,w*2)
			if i == 0:
				h = clampf(w*1.82,630,850)
			var width := h*tex.get_width()/tex.get_height()
			var pic := Rect2(x+(w-width)/2,205+sin(clock*1.4+i)*4,width,h)
			if i == 0:
				draw_texture_rect(tex,pic,false)
				continue
			# Soften the cropped inner edges of the two full-height portraits.
			var split := 0.78 if i == 0 else 0.22
			for span in [Vector2(0,split),Vector2(split,1)]:
				var uv := PackedVector2Array([Vector2(span.x,0),Vector2(span.y,0),Vector2(span.y,1),Vector2(span.x,1)])
				var vertices := PackedVector2Array()
				var colors := PackedColorArray()
				for v in uv:
					vertices.append(pic.position+pic.size*v)
					colors.append(Color(WHITE,0 if v.x==1-i else 1))
				draw_polygon(vertices,colors,uv,tex)
	draw_texture_rect(shade,Rect2(Vector2.ZERO,size),false)
	for i in 38:
		var point := Vector2(fposmod(i*347.9+sin(clock+i)*17,size.x),900-fposmod(i*79.0+clock*(14+i%9),900))
		_star(point,2.5+sin(clock*2+i),Color(GOLD,0.48))
	if mode != Mode.MENU:
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.015,0.02,0.04,0.52))
		if mode==Mode.RULES:
			_rules()
		elif mode==Mode.SETTINGS:
			_settings_screen()
		else:
			_box(Rect2(center-Vector2(210,220),Vector2(420,440)),PANEL,18,EDGE,18)
			draw_texture_rect(art("title"),Rect2(center-Vector2(155,176),Vector2(310,103)),false)
			_text("제작자 정보",center-Vector2(0,22),24,GOLD)
			_text("2026년  정상혁 제작",center+Vector2(0,38),30,WHITE,HORIZONTAL_ALIGNMENT_CENTER,384)
			primary_area = Rect2(center.x-146,center.y+112,292,58)
			_action(primary_area,"돌아가기")
		return
	var tw := minf(770,size.x-44)
	draw_texture_rect(art("title"),Rect2(center.x-tw/2,188-tw/6,tw,tw/3),false)
	for i in 2:
		var area := _language_button(i)
		var active := i == int(game.english)
		_box(area,GOLD if active else PANEL,10,WHITE if area.has_point(get_local_mouse_position()) else EDGE,5)
		var label := "English" if i else ("Korean" if game.english else "한국어")
		_text(label,area.get_center(),19,INK if active else WHITE)
	for i in menu_count:
		var area := _menu_row(i)
		var active := i==menu_index
		_box(area,GOLD if active else PANEL,10,WHITE if active else EDGE,10)
		_text(MENU_LABELS[i],area.get_center(),28,INK if active else WHITE)
		if active:
			for side in [-1,1]:
				_star(area.get_center()+Vector2(side*136,0),10,Color("#865124"))
	_box(Rect2(center.x-145,790,290,43),PANEL,20)
	_text(_t("최고 점수    %s") % _number(best),Vector2(center.x,811),20,GOLD)

func _slider(row: int) -> Rect2:
	return Rect2(center.x-165,303+94*row,330,10)

func _display_button(index: int) -> Rect2:
	return Rect2(center.x-169+175*index,480,163,54)

func _reset_button() -> Rect2:
	return Rect2(center.x-169,557,338,54)

func _reset_choice(i: int) -> Rect2:
	return Rect2(center.x-168+174*i,501,162,54)

func _reset_dialog() -> void:
	_box(Rect2(center-Vector2(213,155),Vector2(426,310)),Color("#10121bfc"),18,EDGE,18)
	_text("최고 기록 초기화",center-Vector2(0,96),30,GOLD)
	_text(_t("최고 기록 %s점을 지울까요?") % _number(best),center-Vector2(0,30),22)
	_text("초기화한 기록은 복구할 수 없습니다.",center+Vector2(0,10),17,DIM)
	for i in 2:
		var area := _reset_choice(i)
		var focus := i==int(reset_selected)
		var tone := CORAL if i else GOLD
		_box(area,tone if focus else INK,9,WHITE if area.has_point(get_local_mouse_position()) else tone)
		_text("초기화" if i else "취소",area.get_center(),22,INK if focus else WHITE)

func _setting_at(point: Vector2) -> int:
	if reset_prompt:
		return 3 if _reset_choice(0).has_point(point) or _reset_choice(1).has_point(point) else -1
	if _reset_button().has_point(point):
		return 3
	for i in 2:
		if _slider(i).grow(16).has_point(point):
			return i
		if _display_button(i).has_point(point):
			return 2
	return 4 if primary_area.has_point(point) else -1

func _settings_screen() -> void:
	if reset_prompt:
		_reset_dialog()
		return
	_box(Rect2(center-Vector2(215,314),Vector2(430,628)),Color("#10121bfa"),18,EDGE,18)
	_text("설정",Vector2(center.x,193),38,GOLD)
	draw_line(Vector2(center.x-167,227),Vector2(center.x+167,227),Color(EDGE,0.5),1.5)
	_star(Vector2(center.x,227),8,GOLD)
	for i in 3:
		var y := 267.0+94*i
		_text(["배경음악","효과음","화면 모드"][i],Vector2(center.x-167,y),23,GOLD if setting_row==i else WHITE,HORIZONTAL_ALIGNMENT_LEFT)
		if setting_row==i:
			_star(Vector2(center.x-186,y),7,GOLD)
		if i==2:
			break
		_text("%d%%" % levels[i],Vector2(center.x+166,y),22,DIM,HORIZONTAL_ALIGNMENT_RIGHT)
		var bar := _slider(i)
		_box(bar,Color("#393b4a"),5)
		var extent := bar.size.x * levels[i]/100.0
		if extent>0:
			_box(Rect2(bar.position,Vector2(extent,bar.size.y)),GOLD,5)
		var knob := bar.position+Vector2(extent,5)
		draw_circle(knob,13,INK,true,-1,true)
		draw_circle(knob,10,WHITE if setting_row==i else GOLD,true,-1,true)
	for i in 2:
		var area := _display_button(i)
		var selected := i==int(fullscreen)
		_box(area,GOLD if selected else INK,9,GOLD if selected or area.has_point(get_local_mouse_position()) else Color("#595665"))
		_text("전체 화면" if i else "창 모드",area.get_center(),21,INK if selected else WHITE)
	var reset := _reset_button()
	var active := setting_row==3 or reset.has_point(get_local_mouse_position())
	_box(reset,Color("#522332") if active else Color("#261c29"),9,CORAL if active else Color("#915665"))
	_text("최고 기록 초기화",reset.get_center(),21,CORAL)
	var status := reset_message if reset_message!="" else "변경한 설정은 자동으로 저장됩니다"
	_text("저장하지 못했습니다" if save_error else status,Vector2(center.x,638),17,CORAL if save_error else DIM)
	primary_area = Rect2(center.x-168,666,336,58)
	_action(primary_area,"일시정지로 돌아가기" if mode==Mode.PAUSE_SETTINGS else "돌아가기")
	if setting_row==4:
		_star(primary_area.position+Vector2(30,29),8,INK)
		_star(primary_area.end-Vector2(30,29),8,INK)

func _rules() -> void:
	_box(Rect2(center-Vector2(215,320),Vector2(430,640)),Color("#10121bf9"),16,EDGE,18)
	_text("게임 규칙",center-Vector2(0,253),36,GOLD)
	var labels := ["단어 입력","보스 공격","체력 회복","연속 정답"]
	var lines := ["단어를 치고 Enter나 스페이스를 누르세요.",_t("%d초마다 나오는 빨간 단어로 공격하세요.") % RoundState.ATTACK_INTERVAL,"초록 단어는 체력 +1, 놓친 단어는 체력 -1","연속 정답 수 × 글자 수만큼 점수를 얻어요."]
	var colors := [GOLD,CORAL,Color("#8bf0ab"),GOLD]
	for i in labels.size():
		var p := center+Vector2(0,-176+i*94)
		_text(labels[i],p,23,colors[i])
		_text(lines[i],p+Vector2(0,35),19,WHITE,HORIZONTAL_ALIGNMENT_CENTER,398)
	_text("적의 체력을 모두 깎으면 승리!",center+Vector2(0,184),21,GOLD)
	primary_area = Rect2(center.x-150,center.y+223,300,57)
	_action(primary_area,"돌아가기")

func _select_screen() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.02,0.025,0.055,0.63))
	draw_texture_rect(art("title"),Rect2(center.x-219,16,438,146),false)
	back_area = Rect2(16,18,120,46)
	if size.x < 740:
		back_area = Rect2(center.x-60,701,120,40)
	_box(back_area,PANEL,10,EDGE)
	_text("메인 메뉴",back_area.get_center(),19,GOLD if back_area.has_point(get_local_mouse_position()) else WHITE)
	var w := minf(334,(size.x-70)/3)
	cards.clear()
	for i in 3:
		var cx := center.x + (i-1)*(w+18)
		var active := chosen==i
		var area := Rect2(cx-w/2,196-(12 if active else 0),w,510)
		cards.append(area)
		var edge := GOLD if active else Color("#73695c")
		if area.has_point(get_local_mouse_position()):
			edge = WHITE
		_box(area.grow(3 if active else 1),edge,7,Color.TRANSPARENT,16)
		_box(area,Color("#12141f"),6)
		var tex := art(game.ART[i])
		var h := minf(338,w*1.68)
		draw_texture_rect_region(tex,Rect2(area.position+Vector2(2,340-h),Vector2(w-4,h)),Rect2(0,0,540,540*h/w),WHITE if active else Color("#c4c4ce"))
		var p := area.position+Vector2(w/2,338)
		draw_line(p-Vector2(w/2,0),p+Vector2(w/2,0),edge,2)
		_star(p,10,edge)
		_text(game.TITLE[i],p+Vector2(0,30),mini(19,int(w/9)),GOLD,HORIZONTAL_ALIGNMENT_CENTER,w-12)
		_text(game.HERO[i],p+Vector2(0,74),mini(38,int(w/4)))
		var desc: String = game.SKILLS[i] if w>250 else ["체력 7","Ctrl 빙결","화염 폭발"][i]
		_text(desc,p+Vector2(0,130),mini(19,int(w/15)+1) if w>250 else 17,DIM,HORIZONTAL_ALIGNMENT_CENTER,w-12)
	primary_area = Rect2(center.x-160,757,320,62)
	_action(primary_area,"모험 시작")
	_text("방향키로 영웅 선택     Enter로 결정",Vector2(center.x,854),18,DIM)

func _action(area: Rect2, label: String) -> void:
	var hover := area.has_point(get_local_mouse_position())
	_box(area,Color("#ffebbd") if hover else GOLD,9,WHITE,7)
	_text(label,area.get_center(),24,INK)

func _pause_row(i: int) -> Rect2:
	return Rect2(center.x-165,394+i*75,330,60)

func _pause_at(point: Vector2) -> int:
	for i in PAUSE_LABELS.size():
		if _pause_row(i).has_point(point):
			return i
	return -1

func _pause_screen() -> void:
	_text("일시정지",Vector2(center.x,193),38,GOLD)
	var p := Vector2(center.x,264)
	_text(_t("스테이지 %d   ·   %s") % [game.stage,_t(game.BOSS[game.boss])],p,24)
	_text(_t("%s점     최고 점수  %s점") % [_number(game.score),_number(best)],p+Vector2(0,43),19,DIM)
	draw_line(Vector2(center.x-165,352),Vector2(center.x+165,352),Color(EDGE,0.5),1.5)
	_star(Vector2(center.x,352),8,GOLD)
	for i in PAUSE_LABELS.size():
		var area := _pause_row(i)
		if i==pause_index:
			_action(area,PAUSE_LABELS[i])
		else:
			_box(area,INK,9,Color(EDGE,0.72))
			_text(PAUSE_LABELS[i],area.get_center(),23)
	var hint := "진행 중인 전투가 종료됩니다" if pause_index>=2 else "Esc  계속하기"
	_text(hint,Vector2(center.x,725),18,GOLD if pause_index>=2 else DIM)

func _result_screen() -> void:
	var won := mode==Mode.CLEAR
	var final := won and game.stage==9
	var title := "마왕 격파!" if final else ("스테이지 클리어" if won else "게임 오버")
	_text(title,Vector2(center.x,184),35,GOLD if won else CORAL,HORIZONTAL_ALIGNMENT_CENTER,400)
	var portrait := Rect2(center.x-51,231,102,102)
	_box(portrait.grow(3),INK,8,EDGE)
	draw_texture_rect(art("boss%d_portrait" % game.boss),portrait,false)
	_text(_t("스테이지 %d   ·   %s") % [game.stage,_t(game.BOSS[game.boss])],Vector2(center.x,366),21,DIM)
	_text(_t("%s점") % _number(game.score),Vector2(center.x,414),36,GOLD)
	_text(_t("최고 점수   %s점") % _number(best),Vector2(center.x,455),18,DIM)
	_box(Rect2(center.x-171,489,342,151),INK,12,Color(EDGE,0.48))
	var labels := ["평균 타수","정확도","최대 연속 입력"]
	var values := [_t("%d타") % game.average_speed(),game.accuracy_text(),_t("%d회") % game.max_combo]
	for i in 3:
		var y := 518+46*i
		_text(labels[i],Vector2(center.x-146,y),20,DIM,HORIZONTAL_ALIGNMENT_LEFT)
		_text(values[i],Vector2(center.x+146,y),23,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	primary_area = Rect2(center.x-171,670,342,58)
	if mode==Mode.OVER and game_over_lock>0:
		_box(primary_area,INK,9,Color(EDGE,0.5))
		_text("영웅 선택",primary_area.get_center(),24,DIM)
	else:
		_action(primary_area,"다음 스테이지" if won and not final else "영웅 선택")

func _dialog() -> void:
	if mode==Mode.PAUSE_SETTINGS:
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.02,0.025,0.05,0.48))
		_settings_screen()
		return
	if mode==Mode.HELP:
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.02,0.025,0.05,0.48))
		_rules()
		return
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.02,0.025,0.05,0.48))
	_box(Rect2(center-Vector2(215,326),Vector2(430,652)),Color("#10121bf9"),16,EDGE,18)
	if mode==Mode.PAUSED:
		_pause_screen()
		return
	if mode in [Mode.CLEAR,Mode.OVER]:
		_result_screen()
		return
	var boss := game.boss
	var title := _t("스테이지 %d") % game.stage
	primary_area = Rect2(center.x-164,670,328,58)
	_text(title,center-Vector2(0,268),35,GOLD)
	var p := center-Vector2(0,142)
	_box(Rect2(p-Vector2(77,77),Vector2(154,154)),INK,9,EDGE)
	draw_texture_rect(art("boss%d_portrait" % boss),Rect2(p-Vector2(74,74),Vector2(148,148)),false)
	_text(game.ALIAS[boss],center-Vector2(0,31),19,DIM)
	_text(game.BOSS[boss],center+Vector2(0,9),40)
	_text(game.SPELL[boss],center+Vector2(0,68),26,GOLD)
	var lines := _t(game.INFO[boss]).split("\n")
	for i in lines.size():
		_text(lines[i],center+Vector2(0,112+i*27),20,WHITE,HORIZONTAL_ALIGNMENT_CENTER,394)
	_text(_t("빨강  공격     초록  회복     분당 %d타") % game.SPEEDS[game.stage-1],center+Vector2(0,185),18,GOLD)
	_action(primary_area,"전투 시작")
