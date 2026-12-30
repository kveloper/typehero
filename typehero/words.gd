extends RefCounted

# 공백으로 구분한 한글 낱말. 게임에 넣기 전에 중복과 음절 수를 검사한다.
const LIST := """
노을 바람 하늘 물결 가을 햇살 구름 달빛 소나기 무지개 바다 별빛 봄비 새벽 햇빛 해변 등대 호수 섬 강물 강가 모래 자갈 조약돌 모래성
바닷가 수평선 지평선 저녁놀 아침놀 저녁 아침 점심 오후 오늘 내일 어제 그제 가끔 언제나 저마다 나무 풀잎 해안 절벽 눈꽃 단풍 솔바람
가로수 가로등 불빛 물방울 빗방울 장마 여름 겨울 눈사람 고드름 눈송이 눈싸움 함박눈 첫눈 벚꽃 꽃잎 꽃밭 꽃다발 봄날 봄바람 산들바람
시냇물 냇가 연못 우물 온천 폭포 계곡 골짜기 동굴 고개 마을 길목 산책 골목길 기차역 우체국 미술관 책방 도서관 학교 교실 운동장 놀이터
연필 공책 책상 칠판 분필 필통 지우개 색연필 그림 물감 종이 종이배 종이학 종이비행기 책갈피 색종이 편지 일기 수첩 사진 엽서 우표 비밀
친구 이웃 가족 언니 오빠 동생 부모님 아버지 어머니 할머니 할아버지 선생님 어린이 어른 동무 소년 소녀 아기 추억 기억 미소 웃음 기쁨 행복
사랑 마음 용기 다짐 약속 꿈결 희망 믿음 설렘 보람 행운 평화 자유 여행 모험 시작 끝 성공 노력 연습 도전 발견 상상 생각 지혜 배려 응원
강아지 고양이 토끼 병아리 오리 나비 잠자리 개구리 반딧불이 다람쥐 도토리 솔방울 사슴 코끼리 여우 늑대 호랑이 고래 돌고래 불가사리 거북이
바다거북 상어 해파리 문어 오징어 물고기 금붕어 갈매기 참새 제비 앵무새 부엉이 올빼미 딱따구리 까치 까마귀 독수리 백조 기린 코뿔소 너구리
소나무 단풍나무 은행나무 느티나무 대나무 버드나무 숲길 들판 잔디 정원 새싹 씨앗 민들레 해바라기 나팔꽃 진달래 개나리 무궁화 수국 장미
봉숭아 코스모스 국화 안개꽃 도라지 토끼풀 강아지풀 네잎클로버 보리 밀가루 쌀밥 고구마 감자 수박 사과 포도 배 복숭아 딸기 귤 자두 감
살구 참외 오렌지 바나나 파인애플 토마토 방울토마토 무화과 석류 오이 호박 배추 양파 당근 버섯 옥수수 땅콩 호두 밤 꿀 설탕 소금 후추
우유 달걀 치즈 식빵 버터 초콜릿 사탕 과자 아이스크림 솜사탕 팥빙수 붕어빵 호떡 달고나 간식 김밥 김치 비빔밥 불고기 된장국 만두 떡볶이
국수 냉면 잡채 수제비 주먹밥 칼국수 김치찌개 반찬 식탁 숟가락 젓가락 그릇 접시 컵 찻잔 주전자 냄비 프라이팬 앞치마 주방 요리 도시락
하루 한글 글자 자음 모음 단어 문장 이야기 동화책 소설 만화책 사전 신문 잡지 낱말 맞춤법 받아쓰기 소리 노래 음악 피아노 기타 바이올린
풍선 비눗방울 놀이공원 회전목마 관람차 그네 미끄럼틀 시소 숨바꼭질 술래잡기 줄넘기 달리기 운동 축구 야구 농구 수영 자전거 배드민턴
비행기 자동차 버스 기차 지하철 정류장 횡단보도 신호등 도로 터널 골목 다리 나침반 지도 방향 동쪽 서쪽 남쪽 북쪽 항구 돛단배 유람선
구두 양말 모자 장갑 목도리 외투 운동화 우산 장화 우비 가방 단추 리본 손수건 주머니 바늘 실 옷장 거울 머리핀 팔찌 반지 손목시계
탁자 소파 의자 서랍 시계 달력 침대 베개 이불 창문 유리 커튼 마루 지붕 굴뚝 계단 현관 대문 열쇠 마당 화분 액자 시골 도시 건물 광장
컴퓨터 키보드 마우스 화면 전화기 휴대전화 사진기 냉장고 세탁기 전자레인지 선풍기 전구 손전등 발전기 로봇 비밀번호 인터넷 인공지능
우주 별자리 북극성 은하수 태양 지구 달 화성 목성 토성 위성 행성 유성 별똥별 우주선 우주정거장 천문대 망원경 돋보기 현미경 과학 수학
직선 곡선 동그라미 세모 네모 삼각형 사각형 직사각형 오각형 육각형 정사각형 색깔 빨강 주황 노랑 초록 파랑 남색 보라 분홍 하얀색 검은색
반짝반짝 살금살금 데굴데굴 보슬보슬 두근두근 알록달록 둥실둥실 포근하다 따뜻하다 시원하다 맑다 고맙다 아름답다 즐겁다 기다리다
모래시계 작은아버지 우리나라 대한민국 태극기 한글날 어린이날 무지개다리 뭉게구름 소꿉놀이 비바람 물수제비 그림자 소풍 보물찾기
해수욕장 자연보호 식물원 동물원 박물관 수족관 체육관 음악회 불꽃놀이 생일선물 크리스마스 이순신 세종대왕 훈민정음 남대문 경복궁 한라산
고속도로 고속버스 주차장 운전면허증 교통안전 자전거도로 일기예보 일기장 공기놀이 가위바위보 봉사활동 초등학교 중학교 고등학교 대학교
소방자동차 무선전화기 해양박물관 해바라기씨 종이접기 탁구공 높이뛰기 멀리뛰기 국립중앙박물관 어린이보호구역 정보통신기술
"""

# 타수별로 한글 낱말과 같은 수의 영어 단어를 둔다.
const ENGLISH := """
go
sun sky sea ice gem oak fly fox owl
moon star dawn dusk lake wave sand reef rain snow wind mist leaf tree root seed moss fern rose lily pine herb
vine rock cave hill peak path road gate wall keep fort king hero mage fire bolt glow gold iron ruby ring helm
soul hope wish song drum bell book page word tale ship sail wolf bear lion deer
light night storm cloud flame spark frost ocean river beach shore creek stone cliff field grass wheat apple
peach grape lemon berry olive honey bread water maple cedar birch daisy bloom thorn petal coral pearl amber
shell scale otter tiger snake shark whale eagle raven crane robin horse sheep mouse puppy fairy giant troll
ghost witch dwarf queen crown sword spear arrow lance armor boots cloak guard tower magic spell curse charm
quest brave dream heart power grace skill focus speed score combo bonus flash blaze ember smoke steam misty
snowy sunny shade comet earth world space orbit north south trail train wheel clock watch piano flute voice
sound music dance laugh smile story paper brush paint glass plate spoon sugar cream toast fruit melon chest
torch forge craft steel chain jewel
kitten bridge silver golden copper bronze shield helmet dagger hammer castle palace throne temple chapel
forest jungle meadow valley island desert garden flower branch breeze stream spring summer autumn winter
sunset shadow spirit dragon goblin knight wizard archer hunter ranger healer pirate sailor prince battle
attack defend health energy secret wonder wisdom legend scroll letter symbol pencil school friend family
travel memory rhythm melody guitar violin candle window pillow mirror carpet basket bottle kettle dinner
butter cheese orange cherry banana tomato potato carrot pepper walnut almond cookie muffin rabbit turtle
monkey parrot pigeon salmon spider beetle falcon badger donkey weasel lizard rocket planet meteor galaxy
harbor anchor vessel tunnel street market museum square circle purple yellow indigo violet bright hidden
silent frozen
inkling sunrise village crystal warrior soldier captain kingdom unicorn phoenix griffin monster vampire
sorcery thunder rainbow blossom orchard diamond emerald fortune victory courage freedom journey lantern
compass horizon glacier feather dolphin penguin panther sparrow buffalo giraffe chicken cricket lobster
octopus pumpkin coconut apricot cabbage pancake biscuit kitchen blanket picture writing history library
teacher student morning evening bicycle airport station balloon whistle trumpet
guardian champion princess sorcerer treasure fortress mountain woodland sapphire amethyst obsidian gemstone
sunlight moonbeam raindrop snowball snowdrop sunshine midnight daylight campfire wildfire seashore lakeside
hillside starfish elephant kangaroo tortoise flamingo hedgehog squirrel bluebird mushroom broccoli cucumber
sandwich cinnamon doughnut lemonade postcard notebook alphabet keyboard painting activity exercise hospital
building fountain monument carriage airplane sailboat backpack umbrella necklace bracelet earrings birthday
festival musician laughter kindness strength surprise patience
waterfall starlight dragonfly cathedral adventure telescope nightmare lightning snowflake snowstorm hurricane
avalanche butterfly fireflies crocodile jellyfish sunflower evergreen raspberry blueberry pineapple chocolate
breakfast spaghetti vegetable afternoon classroom bookstore newspaper telephone spaceship satellite astronaut
scientist orchestra happiness challenge discovery mountains carefully
blacksmith lighthouse stronghold earthquake snowflakes cloudburst rainforest wilderness friendship confidence
protection expedition mysterious strawberry watermelon playground basketball skateboard helicopter motorcycle
microscope dictionary television headphones instrument photograph reflection tournament watercolor fingertips
starstruck peppermint cheesecake typewriter blackboard
thunderbolt battlefield enchantment candlelight countryside grasshopper hummingbird pomegranate cauliflower
celebration imagination opportunity inspiration underground observation
thunderstorm battleground strawberries championship neighborhood conversation civilization architecture
encyclopedia appreciation refrigerator intelligence acceleration construction presentation thundercloud
constellation
transformation
congratulations
responsibilities misunderstanding
counterrevolutionaries
"""

static func pool() -> Array[String]:
	var seen := {}
	var words: Array[String] = []
	for word in LIST.replace("\r", "").replace("\n", " ").split(" ", false):
		if word.length() > 7 or seen.has(word):
			continue
		for i in word.length():
			assert(word.unicode_at(i) >= 0xac00 and word.unicode_at(i) <= 0xd7a3)
		words.append(word)
		seen[word] = true
	return words

# 같은 난수로 선택한 낱말은 언어와 무관하게 동일한 타수를 사용한다.
static func english_pool(korean: Array[String], strokes: Callable) -> Array[String]:
	var by_length := {}
	for word in ENGLISH.replace("\r", "").replace("\n", " ").split(" ", false):
		if not by_length.has(word.length()):
			by_length[word.length()] = []
		by_length[word.length()].append(word)
	var words: Array[String] = []
	for word in korean:
		var count: int = strokes.call(word)
		assert(by_length.has(count) and not by_length[count].is_empty(), "Missing %d-letter word" % count)
		words.append(by_length[count].pop_back())
	return words
