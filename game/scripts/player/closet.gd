extends RefCounted

const ITEMS := {"orange":["top",10,"ee7335","Мандарин","Tangerine"],
	"blue":["top",10,"3974de","Лагуна","Lagoon"],
	"rose":["top",10,"eb497a","Сакура","Cherry"],
	"mint":["top",10,"12ad91","Мята","Mint"],
	"varsity":["top",850,"ad223b","Бомбер «Север»","Varsity"],
	"parka":["top",1850,"234557","Полярник","Arctic"],
	"hood":["top",750,"8456c6","Худи «Ночь»","Night hoodie"],
	"alps":["top",2700,"e9eef8","Альпы","Alps"],
	"denim":["pants",350,"385d95","Джинсы","Jeans"],
	"cargo":["pants",650,"465e54","Карго","Cargo"],
	"jog":["pants",580,"252841","Джоггеры","Joggers"],
	"ice":["pants",790,"d1e4f0","Лыжные брюки","Ski pants"],
	"hike":["boots",420,"a66037","Треккинг","Hikers"],
	"sneak":["boots",850,"f5fafc","Кеды","Trainers"],
	"storm":["boots",970,"222d44","Шторм","Storm"],
	"santa":["hat",450,"df3245","Колпак","Santa hat"],
	"beanie":["hat",310,"138b97","Помпон","Pom-pom"],
	"cap":["hat",540,"263057","Кепка","Cap"],
	"crown":["hat",5000,"ffc453","Корона","Crown"],
	"scarf":["extra",300,"fa4948","Шарф","Scarf"],
	"shades":["extra",840,"142438","Очки","Shades"],
	"pack":["extra",1250,"c88644","Рюкзак","Backpack"],
	"phones":["extra",1270,"7558e4","Наушники","Headset"],
	"frost":["cast",2200,"46ddff","Ледяной луч","Glacier"],
	"comet":["cast",5200,"ffbe32","Комета","Comet"],
	"nova":["cast",7800,"df65ff","Аврора","Aurora"]}
const PARTS := ["top","pants","boots","hat","extra","cast"]
const BASE := {"body":"man"}
const SHOW := {"body":"man","top":"varsity","pants":"denim","boots":"sneak","hat":"beanie","extra":"scarf"}

static func paint(id: String,fallback := "ffffff") -> String:
	return ITEMS[id][2] if ITEMS.has(id) else fallback

static func try_on(look: Dictionary,id: String) -> Dictionary:
	var result := look.duplicate()
	if ITEMS.has(id): result[ITEMS[id][0]] = id
	return result

static func number(value: int) -> String:
	var s := str(value)
	var index := s.length()-3
	while index>0:
		s = s.insert(index," ")
		index -= 3
	return s
