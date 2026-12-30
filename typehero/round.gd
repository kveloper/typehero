extends RefCounted

signal hit(drop: Drop, points: int)
signal missed(drop: Drop)
signal effect(sound: String, message: String)

enum { NORMAL, ATTACK, HEAL, FIRE, FAST, WRAPPED }
const SPEEDS := [200,200,200,300,300,300,400,400,400]
const SPEED_WINDOW := 10.0
const ATTACK_INTERVAL := 10.0
const GROUND := 782.0
const LIMIT := 756.0
const HERO := ["라이노","카린","이그니스"]
const TITLE := ["견습 키보드 워리어","얼음 요정","왕국의 불꽃"]
const ART := ["warrior","snow_fairy","knight"]
const SKILLS := ["최대 체력 7로 전투 시작","Ctrl  빙결  •  5초간 낙하 속도 절반","불타는 단어  •  화면 전체 제거"]
const BOSS := ["","본즈","우루무스","풀리오","울바르","잘탄","멜리카","그노도르","카트리나","텐키리스"]
const ALIAS := ["","마계의 해골 졸병","저주받은 나무","천년 썩은 미라","늑대인간","탐욕덩어리 군단장","유혹의 목소리","마왕의 오른팔","마계 사제","키보드의 마왕"]
const SPELL := ["","해골 단어","나무뿌리","붕대 감기","늑대인간의 발톱","무거운 일격","정신혼미","일격과 단단한 갑주","악마의 속삭임","마왕의 심장"]
const INFO := ["","10초마다 1.3배 빠른\n해골 단어가 떨어집니다.","공격할 때마다 20% 확률로\n뿌리가 공격을 막습니다.","공격 단어가 20% 확률로\n붕대에 감겨 공격력을 잃습니다.","15초마다 1.3배 빠른\n발톱 단어가 떨어집니다.","20초마다 5초 동안\n단어 생성량이 1.3배가 됩니다.","10초마다 뒤집힌 단어가 나옵니다.\n화면에 보이는 순서로 입력하세요.","20초마다 1.3배 빠른 단어가 나오고\n20% 확률로 공격을 막습니다.","모든 단어가 거꾸로 떨어집니다.\n화면에 보이는 순서로 입력하세요.","최종 보스의 체력은 10입니다.\n빨간 단어로 열 번 공격하세요."]

class Drop:
	var word: String
	var x: float
	var y := 0.0
	var kind := 0
	var reversed := false
	var cost := 0

const Words := preload("res://words.gd")
var korean_words := Words.pool()
var english_words := Words.english_pool(korean_words, strokes)
var english := false
var words: Array[String]:
	get: return english_words if english else korean_words
var drops: Array[Drop] = []
var rng := RandomNumberGenerator.new()
var order := []
var stage := 1
var score := 0
var hero := 0
var boss := 1
var hearts := 7
var hp := 5
var combo := 0
var max_combo := 0
var attempts := 0
var correct := 0
var total_strokes := 0
var recent_strokes := 0
var submissions: Array[Vector2] = []
var elapsed := 0.0
var next_attack := ATTACK_INTERVAL
var next_spell := 10.0
var freeze := 0.0
var cooldown := 0.0
var heavy := 0.0
var budget := 0.0
var last_side := 0
var max_hearts: int:
	get: return 7 if hero == 0 else 5
var max_hp: int:
	get: return 10 if boss == 9 else 5

func reset(chosen := 0) -> void:
	hero = chosen
	score = 0
	order.clear()
	for group in [[1,2,3],[4,5,6],[7,8],[9]]:
		group.shuffle()
		order.append_array(group)
	enter(1)

func enter(number: int) -> void:
	stage = number
	boss = order[stage-1]
	drops.clear()
	hearts = max_hearts
	hp = max_hp
	combo = 0
	max_combo = 0
	attempts = 0
	correct = 0
	total_strokes = 0
	recent_strokes = 0
	submissions.clear()
	budget = 0
	elapsed = 0
	next_attack = ATTACK_INTERVAL
	next_spell = spell_period()
	freeze = 0
	cooldown = 0
	heavy = 0

func spell_period() -> float:
	return {1:10.0,4:15.0,5:20.0,6:10.0,7:20.0}.get(boss,INF)

func ice() -> void:
	if hero == 1 and cooldown <= 0:
		freeze = 5
		cooldown = 20
		effect.emit("ice","빙결")

# 두벌식 음절을 초성, 중성, 종성으로 분해해 복합 모음과 겹받침을 각각 두 타로 센다.
static func strokes(word: String) -> int:
	var n := 0
	for c in word:
		var syllable := c.unicode_at(0) - 0xac00
		if syllable < 0 or syllable > 0xd7a3 - 0xac00:
			n += 1
			continue
		var vowel := floori(syllable / 28.0) % 21
		var tail := syllable % 28
		n += 2 + int(vowel in [9,10,11,14,15,16,19]) + int(tail != 0)
		n += int(tail in [3,5,6,9,10,11,12,13,14,15,18])
	return n

func current_speed() -> int:
	return roundi(recent_strokes * 60.0 / clampf(elapsed,1.0,SPEED_WINDOW))

func average_speed() -> int:
	return roundi(total_strokes * 60.0 / maxf(elapsed,1.0))

func accuracy_text() -> String:
	return "%.1f%%" % (100.0 * correct / attempts) if attempts else "-"

func spawn(kind := NORMAL, reverse := false) -> Drop:
	var d := Drop.new()
	d.kind = kind
	if kind == NORMAL:
		var roll := rng.randf()
		if roll < 0.025:
			d.kind = HEAL
		elif hero == 2 and roll < 0.075:
			d.kind = FIRE
	elif kind == ATTACK and boss == 3 and rng.randf() < 0.2:
		d.kind = WRAPPED
		effect.emit("curse",SPELL[boss])
	d.reversed = reverse or boss == 8
	while true:
		var original := words[rng.randi_range(0,words.size()-1)]
		d.word = original.reverse() if d.reversed else original
		if not drops.any(func(other: Drop): return other.word == d.word):
			break
	last_side = 1 - last_side
	d.x = 0.25 if last_side == 0 else 0.75
	d.cost = strokes(d.word)
	drops.append(d)
	budget -= d.cost
	return d

func advance(delta: float) -> void:
	while delta > 0 and hearts > 0 and hp > 0:
		var dt := minf(delta,0.05)
		_tick(dt)
		delta -= dt
	while not submissions.is_empty() and submissions[0].x <= elapsed - SPEED_WINDOW:
		recent_strokes -= int(submissions[0].y)
		submissions.pop_front()

func _tick(dt: float) -> void:
	elapsed += dt
	var distance := (72 + 4 * floori((stage-1)/3.0)) * dt * (0.5 if freeze > 0 else 1.0)
	for i in range(drops.size()-1,-1,-1):
		var d := drops[i]
		d.y += distance * (1.3 if d.kind == FAST else 1.0)
		if d.y >= LIMIT:
			drops.remove_at(i)
			hearts -= 1
			combo = 0
			missed.emit(d)
			if hearts == 0:
				return
	freeze = maxf(0,freeze-dt)
	cooldown = maxf(0,cooldown-dt)
	var boosted_time := minf(heavy,dt)
	heavy -= boosted_time
	budget += (dt + 0.3 * boosted_time) * SPEEDS[stage-1] / 60.0
	if elapsed + 0.000001 >= next_attack:
		spawn(ATTACK)
		next_attack += ATTACK_INTERVAL
	if elapsed + 0.000001 >= next_spell:
		next_spell += spell_period()
		if boss == 5:
			heavy = 5
		else:
			spawn(NORMAL if boss == 6 else FAST,boss == 6)
		effect.emit("curse", "일격" if boss == 7 else SPELL[boss])
	if budget >= 0:
		spawn()

func submit(answer: String) -> bool:
	if hearts <= 0 or hp <= 0 or answer.is_empty():
		return false
	if english:
		answer = answer.to_lower()
	var count := answer.length() if english else strokes(answer)
	attempts += 1
	total_strokes += count
	recent_strokes += count
	submissions.append(Vector2(elapsed,count))
	for d in drops:
		if d.word != answer:
			continue
		combo += 1
		max_combo = maxi(max_combo,combo)
		correct += 1
		var points := answer.length() * combo
		score += points
		drops.erase(d)
		hit.emit(d,points)
		match d.kind:
			ATTACK:
				_attack()
			HEAL:
				var full := hearts == max_hearts
				hearts = mini(max_hearts,hearts+1)
				effect.emit("word" if full else "heal","최대 체력" if full else "체력 +1")
			FIRE:
				for other in drops:
					hit.emit(other,0)
					if other.kind == ATTACK and hp > 0:
						_attack()
				drops.clear()
				effect.emit("fire","화염 폭발")
			_:
				effect.emit("word","")
		return true
	if combo > 0:
		effect.emit("break","")
	combo = 0
	return false


func _attack() -> void:
	if boss in [2,7] and rng.randf() < 0.2:
		effect.emit("attack","")
		effect.emit("curse","나무뿌리 방어" if boss == 2 else "단단한 갑주 방어")
	else:
		hp -= 1
		effect.emit("attack","공격 성공")
