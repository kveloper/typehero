extends RefCounted

# 두벌식 영문 키 입력도 완성형 한글로 표시한다. 한글 IME는 LineEdit에서 처리한다.
const INITIAL := ["r","R","s","e","E","f","a","q","Q","t","T","d","w","W","c","z","x","v","g"]
const VOWEL := ["k","o","i","O","j","p","u","P","h","hk","ho","hl","y","n","nj","np","nl","b","m","ml","l"]
const FINAL := ["","r","R","rt","s","sw","sg","e","f","fr","fa","fq","ft","fx","fv","fg","a","q","qt","t","T","d","w","c","z","x","v","g"]
const CONSONANTS := "ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ"

static func compose(keys: String) -> String:
	var result := ""
	var i := 0
	while i < keys.length():
		var first := INITIAL.find(keys[i])
		i += 1
		if first < 0:
			result += String.chr(0x314f + VOWEL.find(keys[i - 1]))
			continue
		if i == keys.length() or not VOWEL.has(keys[i]):
			result += CONSONANTS[first]
			continue
		var middle := VOWEL.find(keys[i])
		i += 1
		if i < keys.length() and VOWEL.has(keys.substr(i - 1, 2)):
			middle = VOWEL.find(keys.substr(i - 1, 2))
			i += 1
		# A consonant followed by a vowel starts the next syllable.
		var tail := ""
		while i < keys.length() and FINAL.has(tail + keys[i]):
			if i + 1 < keys.length() and VOWEL.has(keys[i + 1]):
				break
			tail += keys[i]
			i += 1
		result += String.chr(0xac00 + (first * 21 + middle) * 28 + FINAL.find(tail))
	return result
