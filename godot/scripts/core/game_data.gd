class_name GameData
extends RefCounted

const SAVE_VERSION: int = 3
const APP_VERSION_CODE: int = 5
const APP_VERSION_NAME: String = "1.3.1"
const UPDATE_METADATA_URL: String = "https://github.com/YiESan829/taoyuan/releases/latest/download/version.json"
const UPDATE_FALLBACK_APK_URL: String = "https://github.com/YiESan829/taoyuan/releases/latest/download/taoyuan-android.apk"

const MAX_OFFLINE_SECONDS: float = 4.0 * 3600.0
const WORKSHOP_MAX_QUEUE: int = 3
const WATER_SPEED_MULTIPLIER: float = 1.65
const DAY_LENGTH_SECONDS: float = 240.0
const COURTYARD_COLS: int = 6
const COURTYARD_ROWS: int = 4

const WEATHER_ORDER: Array[String] = ["sunny", "rain", "blossom"]
const WEATHERS: Dictionary = {
	"sunny": {"id": "sunny", "name": "晴空微风", "short": "晴", "duration": 95.0, "desc": "风和日丽，云卷云舒"},
	"rain": {"id": "rain", "name": "山间细雨", "short": "细雨", "duration": 45.0, "desc": "润物无声，自动浇灌全部梯田"},
	"blossom": {"id": "blossom", "name": "十里花风", "short": "花风", "duration": 55.0, "desc": "春风拂过，漫天桃花瓣纷飞"}
}

const CROP_ORDER: Array[String] = [
	"wheat", "radish_veg", "cabbage", "tomato",
	"rice", "soybean", "eggplant",
	"chili", "sugarcane", "peach"
]
const CROPS: Dictionary = {
	"wheat": {
		"id": "wheat", "name": "小麦", "icon": "麦", "grow_time": 12.0,
		"seed_cost": 2, "sell_price": 6, "yield_count": 2, "xp": 4, "unlock_level": 1,
		"sprite": "res://assets/sprites/crop_wheat.png",
		"color": Color("#E2B74B"), "stalk_color": Color("#8CA852"),
		"desc": "金黄饱满，可磨成细腻面粉"
	},
	"radish_veg": {
		"id": "radish_veg", "name": "白萝卜", "icon": "萝", "grow_time": 14.0,
		"seed_cost": 3, "sell_price": 8, "yield_count": 2, "xp": 5, "unlock_level": 1,
		"sprite": "res://assets/sprites/crop_radish_veg.png",
		"color": Color("#F4EFE1"), "stalk_color": Color("#62A858"),
		"desc": "水灵脆甜，萝萝山最地道的小萝卜"
	},
	"cabbage": {
		"id": "cabbage", "name": "小白菜", "icon": "菜", "grow_time": 16.0,
		"seed_cost": 4, "sell_price": 10, "yield_count": 2, "xp": 6, "unlock_level": 1,
		"sprite": "res://assets/sprites/crop_cabbage.png",
		"color": Color("#7BC06B"), "stalk_color": Color("#4E8C44"),
		"desc": "水灵脆嫩，清炒腌渍皆相宜"
	},
	"tomato": {
		"id": "tomato", "name": "红番茄", "icon": "茄", "grow_time": 20.0,
		"seed_cost": 5, "sell_price": 13, "yield_count": 2, "xp": 8, "unlock_level": 1,
		"sprite": "res://assets/sprites/crop_tomato.png",
		"color": Color("#E35842"), "stalk_color": Color("#559148"),
		"desc": "阳光晒得红扑扑，酸甜多汁最宜做卤"
	},
	"rice": {
		"id": "rice", "name": "水稻", "icon": "稻", "grow_time": 22.0,
		"seed_cost": 6, "sell_price": 15, "yield_count": 2, "xp": 9, "unlock_level": 2,
		"sprite": "res://assets/sprites/crop_rice.png",
		"color": Color("#DFCA6E"), "stalk_color": Color("#6D9E4C"),
		"desc": "山泉灌溉，煮饭米香四溢"
	},
	"soybean": {
		"id": "soybean", "name": "黄豆", "icon": "豆", "grow_time": 26.0,
		"seed_cost": 8, "sell_price": 19, "yield_count": 2, "xp": 12, "unlock_level": 2,
		"sprite": "res://assets/sprites/crop_soybean.png",
		"color": Color("#C8A858"), "stalk_color": Color("#5B8D47"),
		"desc": "粒大油润，点浆做豆腐的上品"
	},
	"eggplant": {
		"id": "eggplant", "name": "紫茄子", "icon": "紫", "grow_time": 28.0,
		"seed_cost": 9, "sell_price": 22, "yield_count": 2, "xp": 13, "unlock_level": 2,
		"sprite": "res://assets/sprites/crop_eggplant.png",
		"color": Color("#6F4B8A"), "stalk_color": Color("#528546"),
		"desc": "油亮紫润，红烧清蒸都绵软入味"
	},
	"chili": {
		"id": "chili", "name": "朝天椒", "icon": "辣", "grow_time": 32.0,
		"seed_cost": 11, "sell_price": 26, "yield_count": 2, "xp": 15, "unlock_level": 3,
		"sprite": "res://assets/sprites/crop_chili.png",
		"color": Color("#D93D32"), "stalk_color": Color("#4C8242"),
		"desc": "火红鲜辣，农家川味菜的灵魂"
	},
	"sugarcane": {
		"id": "sugarcane", "name": "甘蔗", "icon": "蔗", "grow_time": 34.0,
		"seed_cost": 12, "sell_price": 28, "yield_count": 2, "xp": 16, "unlock_level": 3,
		"sprite": "res://assets/sprites/crop_sugarcane.png",
		"color": Color("#73AC5E"), "stalk_color": Color("#497A3E"),
		"desc": "清甜多汁，熬煮古法红糖"
	},
	"peach": {
		"id": "peach", "name": "仙桃", "icon": "桃", "grow_time": 46.0,
		"seed_cost": 18, "sell_price": 44, "yield_count": 2, "xp": 24, "unlock_level": 4,
		"sprite": "res://assets/sprites/crop_peach.png",
		"color": Color("#F2939B"), "stalk_color": Color("#7A5448"),
		"desc": "萝萝山灵果，可酿十里桃花酿"
	}
}

const WORKSHOP_ORDER: Array[String] = ["mill", "pickle", "tofu", "sugar"]
const WORKSHOPS: Dictionary = {
	"mill": {
		"id": "mill", "name": "石磨坊", "unlock_level": 1, "unlock_cost": 0,
		"product_id": "flour", "product_name": "面粉",
		"product_sprite": "res://assets/sprites/craft_flour.png",
		"inputs": {"wheat": 2}, "duration": 12.0, "yield_count": 1, "sell_price": 20, "xp": 10,
		"desc": "细细石磨，将小麦碾作雪白面粉"
	},
	"pickle": {
		"id": "pickle", "name": "腌菜缸", "unlock_level": 2, "unlock_cost": 45,
		"product_id": "pickle", "product_name": "酸白菜",
		"product_sprite": "res://assets/sprites/craft_pickle.png",
		"inputs": {"cabbage": 2}, "duration": 15.0, "yield_count": 1, "sell_price": 32, "xp": 13,
		"desc": "山泉老卤腌制，酸香开胃"
	},
	"tofu": {
		"id": "tofu", "name": "豆腐坊", "unlock_level": 2, "unlock_cost": 65,
		"product_id": "tofu", "product_name": "嫩豆腐",
		"product_sprite": "res://assets/sprites/craft_tofu.png",
		"inputs": {"soybean": 2}, "duration": 18.0, "yield_count": 1, "sell_price": 52, "xp": 18,
		"desc": "石膏慢点，入口如云朵般细嫩"
	},
	"sugar": {
		"id": "sugar", "name": "制糖坊", "unlock_level": 3, "unlock_cost": 110,
		"product_id": "brown_sugar", "product_name": "古法红糖",
		"product_sprite": "res://assets/sprites/craft_brown_sugar.png",
		"inputs": {"sugarcane": 2}, "duration": 22.0, "yield_count": 1, "sell_price": 72, "xp": 24,
		"desc": "柴火慢熬甘蔗汁，焦甜暖胃"
	}
}

const RECIPE_ORDER: Array[String] = [
	"stir_fry_cabbage", "radish_soup", "flatbread", "tomato_noodles",
	"egg_fried_rice", "braised_eggplant", "mapo_tofu",
	"pickled_radish", "spicy_tofu", "sweet_rice_cake",
	"peach_wine", "feast_hotpot"
]
const RECIPES: Dictionary = {
	"stir_fry_cabbage": {
		"id": "stir_fry_cabbage", "name": "清炒小白菜", "unlock_level": 1,
		"sprite": "res://assets/sprites/dish_stir_fry_cabbage.png",
		"inputs": {"cabbage": 2}, "sell_price": 30, "xp": 12,
		"desc": "脆嫩翠绿，最家常的田园清香"
	},
	"radish_soup": {
		"id": "radish_soup", "name": "清炖萝卜汤", "unlock_level": 1,
		"sprite": "res://assets/sprites/dish_radish_soup.png",
		"inputs": {"radish_veg": 2}, "sell_price": 32, "xp": 14,
		"desc": "清甜暖胃，山中微凉时最宜来一碗"
	},
	"flatbread": {
		"id": "flatbread", "name": "麦香葱油饼", "unlock_level": 1,
		"sprite": "res://assets/sprites/dish_flatbread.png",
		"inputs": {"flour": 1, "wheat": 1}, "sell_price": 38, "xp": 16,
		"desc": "外酥里软，出锅香气飘半山"
	},
	"tomato_noodles": {
		"id": "tomato_noodles", "name": "番茄打卤面", "unlock_level": 1,
		"sprite": "res://assets/sprites/dish_tomato_noodles.png",
		"inputs": {"flour": 1, "tomato": 2}, "sell_price": 48, "xp": 20,
		"desc": "酸甜浓汤裹满手工面，鲜美开胃"
	},
	"egg_fried_rice": {
		"id": "egg_fried_rice", "name": "田园菜炒饭", "unlock_level": 2,
		"sprite": "res://assets/sprites/dish_egg_fried_rice.png",
		"inputs": {"rice": 2, "cabbage": 1}, "sell_price": 56, "xp": 22,
		"desc": "米粒金黄松散，萝萝最爱吃"
	},
	"braised_eggplant": {
		"id": "braised_eggplant", "name": "红烧嫩茄子", "unlock_level": 2,
		"sprite": "res://assets/sprites/dish_braised_eggplant.png",
		"inputs": {"eggplant": 2, "soybean": 1}, "sell_price": 74, "xp": 28,
		"desc": "酱香浓郁，绵软入口即化"
	},
	"mapo_tofu": {
		"id": "mapo_tofu", "name": "山家酸菜豆腐", "unlock_level": 2,
		"sprite": "res://assets/sprites/dish_mapo_tofu.png",
		"inputs": {"tofu": 1, "pickle": 1}, "sell_price": 105, "xp": 34,
		"desc": "鲜酸滚烫，配米饭能吃三大碗"
	},
	"pickled_radish": {
		"id": "pickled_radish", "name": "糖醋脆萝卜", "unlock_level": 3,
		"sprite": "res://assets/sprites/dish_pickled_radish.png",
		"inputs": {"radish_veg": 2, "brown_sugar": 1}, "sell_price": 112, "xp": 36,
		"desc": "爽脆酸甜，最受欢迎的佐餐小菜"
	},
	"spicy_tofu": {
		"id": "spicy_tofu", "name": "川香麻辣豆腐", "unlock_level": 3,
		"sprite": "res://assets/sprites/dish_spicy_tofu.png",
		"inputs": {"tofu": 1, "chili": 2}, "sell_price": 122, "xp": 40,
		"desc": "红油鲜辣嫩滑，干饭必备硬菜"
	},
	"sweet_rice_cake": {
		"id": "sweet_rice_cake", "name": "红糖桂花糕", "unlock_level": 3,
		"sprite": "res://assets/sprites/dish_sweet_rice_cake.png",
		"inputs": {"rice": 2, "brown_sugar": 1}, "sell_price": 135, "xp": 44,
		"desc": "软糯清甜，点缀秋日桂香"
	},
	"peach_wine": {
		"id": "peach_wine", "name": "十里桃花酿", "unlock_level": 4,
		"sprite": "res://assets/sprites/dish_peach_wine.png",
		"inputs": {"peach": 2, "brown_sugar": 1}, "sell_price": 210, "xp": 68,
		"desc": "萝萝山镇山佳酿，清冽回甘"
	},
	"feast_hotpot": {
		"id": "feast_hotpot", "name": "桃源全家福煲", "unlock_level": 4,
		"sprite": "res://assets/sprites/dish_feast_hotpot.png",
		"inputs": {"tofu": 1, "eggplant": 1, "cabbage": 1, "tomato": 1, "chili": 1}, "sell_price": 235, "xp": 78,
		"desc": "满锅鲜蔬慢煨，集一山烟火至味"
	}
}

const DECORATION_ORDER: Array[String] = [
	"peach_tree", "bamboo", "stone_lantern", "lotus_pond", "swing", "pavilion"
]
const DECORATIONS: Dictionary = {
	"peach_tree": {
		"id": "peach_tree", "name": "夭夭桃树", "cost": 40, "comfort": 15, "unlock_level": 1,
		"sprite": "res://assets/sprites/deco_peach_tree.png", "sway": true,
		"desc": "春风吹过，枝头落英缤纷"
	},
	"bamboo": {
		"id": "bamboo", "name": "清风翠竹", "cost": 35, "comfort": 12, "unlock_level": 1,
		"sprite": "res://assets/sprites/deco_bamboo.png", "sway": true,
		"desc": "竹影摇曳，山间清雅之致"
	},
	"stone_lantern": {
		"id": "stone_lantern", "name": "青苔石灯", "cost": 50, "comfort": 18, "unlock_level": 1,
		"sprite": "res://assets/sprites/deco_stone_lantern.png", "sway": false, "glow_night": true,
		"desc": "入夜点亮暖黄烛火，照亮石阶"
	},
	"lotus_pond": {
		"id": "lotus_pond", "name": "荷风莲池", "cost": 115, "comfort": 38, "unlock_level": 2,
		"sprite": "res://assets/sprites/deco_lotus_pond.png", "sway": false,
		"desc": "碧叶浮水，红莲初绽引锦鲤"
	},
	"swing": {
		"id": "swing", "name": "桃木秋千", "cost": 145, "comfort": 48, "unlock_level": 3,
		"sprite": "res://assets/sprites/deco_swing.png", "sway": true,
		"desc": "小萝卜人最爱在此荡悠悠"
	},
	"pavilion": {
		"id": "pavilion", "name": "青瓦凉亭", "cost": 220, "comfort": 75, "unlock_level": 4,
		"sprite": "res://assets/sprites/deco_pavilion.png", "sway": false,
		"desc": "倚栏烹茶，静赏云海青山"
	}
}

const RADISHES: Array[Dictionary] = [
	{
		"id": "gengtian", "name": "耕田萝", "title": "梯田小能手",
		"unlock_level": 1, "unlock_comfort": 0,
		"sprite": "res://assets/sprites/radish_gengtian.png",
		"perk": "梯田作物生长速度 +10%",
		"lines": [
			"哼哧哼哧，今天的泥土真松软萝卜~",
			"浇过山泉水的庄稼长得飞快哦！",
			"麦穗黄澄澄的，看着就开心萝卜~"
		]
	},
	{
		"id": "zuofan", "name": "掌勺萝", "title": "农家小厨神",
		"unlock_level": 1, "unlock_comfort": 0,
		"sprite": "res://assets/sprites/radish_zuofan.png",
		"perk": "下厨 18% 概率多出 1 份热菜",
		"lines": [
			"灶火旺旺的，快来做道拿手好菜吧！",
			"闻到香味了吗？那是桃源的烟火气~",
			"番茄打卤面和葱油饼，客人都夸香~"
		]
	},
	{
		"id": "chanzui", "name": "馋嘴萝", "title": "试吃小团子",
		"unlock_level": 2, "unlock_comfort": 35,
		"sprite": "res://assets/sprites/radish_chanzui.png",
		"perk": "山门食客点菜赏金 +10%",
		"lines": [
			"咕噜咕噜…桂花糕和全家福煲做好了吗？",
			"我只是帮忙闻一闻香不香，才没偷吃！",
			"听说桃花酿甜甜的，能尝一小滴吗？"
		]
	},
	{
		"id": "dadun", "name": "打盹萝", "title": "午睡鉴赏家",
		"unlock_level": 3, "unlock_comfort": 75,
		"sprite": "res://assets/sprites/radish_dadun.png",
		"perk": "浇水立推进度提升至 +18%",
		"lines": [
			"呼噜…桃树荫下最适合晒太阳了…",
			"云朵飘得好慢呀，我们也慢一点吧~",
			"别叫我，我正在梦里帮大家收庄稼萝卜…"
		]
	},
	{
		"id": "banyun", "name": "邮差萝", "title": "蒲公英跑腿",
		"unlock_level": 4, "unlock_comfort": 120,
		"sprite": "res://assets/sprites/radish_banyun.png",
		"perk": "蒲公英订单经验奖励 +20%",
		"lines": [
			"山下的蒲公英订单我都背上来啦！",
			"货郎叔叔夸咱们萝萝山越来越热闹啦~",
			"风吹蒲公英，好运飘满整座山头！"
		]
	},
	{
		"id": "guanhua", "name": "观花萝", "title": "赏景小雅士",
		"unlock_level": 5, "unlock_comfort": 180,
		"sprite": "res://assets/sprites/radish_guanhua.png",
		"perk": "庭院总舒适度额外 +15%",
		"lines": [
			"一片桃花瓣正好落在我头顶叶子上啦~",
			"有山有水有良田，真是好桃源！",
			"夜里石灯亮起来的时候，庭院最温柔啦~"
		]
	}
]

const GOAL_TEMPLATES: Array[Dictionary] = [
	{"metric": "harvest", "title": "丰收农忙：收获 %d 份作物", "base_target": 6, "step": 4, "coins": 28, "xp": 16},
	{"metric": "water", "title": "山泉润田：为梯田浇水 %d 次", "base_target": 3, "step": 2, "coins": 22, "xp": 14},
	{"metric": "craft", "title": "匠心工坊：收取 %d 份工坊成品", "base_target": 2, "step": 1, "coins": 36, "xp": 20},
	{"metric": "cook", "title": "灶火生烟：下厨烹制 %d 道热菜", "base_target": 2, "step": 1, "coins": 40, "xp": 24},
	{"metric": "order", "title": "蒲公英信使：交付 %d 份村民订单", "base_target": 2, "step": 1, "coins": 48, "xp": 26},
	{"metric": "guest", "title": "蓬荜生辉：招待 %d 位山门食客", "base_target": 1, "step": 1, "coins": 55, "xp": 30},
	{"metric": "pet", "title": "萝萝相伴：逗乐小萝卜人 %d 次", "base_target": 2, "step": 1, "coins": 25, "xp": 15}
]

const VILLAGERS: Array[Dictionary] = [
	{"id": "zhu", "name": "朱敬儒", "role": "山脚教书先生", "greeting": "清风徐来，特来求购些山间鲜物。"},
	{"id": "huolang", "name": "货郎", "role": "摇鼓走村货郎", "greeting": "叮咚叮咚！山下乡亲都抢着要萝萝山的特产！"},
	{"id": "chunhua", "name": "春花", "role": "桃溪绣娘", "greeting": "忙完针线活，最想尝一口山上的热饭菜。"},
	{"id": "zhang", "name": "张大爷", "role": "江畔老渔翁", "greeting": "刚收了渔网，换点山货回家下酒喽！"},
	{"id": "xiaoyu", "name": "小渔", "role": "采药童子", "greeting": "顺路采药经过，师父托我带些桃源点心回去！"},
	{"id": "jushi", "name": "青溪居士", "role": "云游琴客", "greeting": "闻得桃花与炊烟之香，不请自来叨扰一顿。"}
]

const PLOT_UNLOCK_COSTS: Array[int] = [0, 0, 0, 0, 0, 0, 30, 55, 85, 120, 170, 230]
const PLOT_UNLOCK_LEVELS: Array[int] = [1, 1, 1, 1, 1, 1, 1, 2, 2, 3, 4, 5]
const LEVEL_XP: Array[int] = [0, 55, 140, 270, 450, 700, 1020, 1450]
const LEVEL_REWARDS: Array[int] = [0, 40, 70, 110, 160, 220, 300, 420]

static func get_item_meta(item_id: String) -> Dictionary:
	if CROPS.has(item_id):
		var c: Dictionary = CROPS[item_id]
		return {"id": item_id, "name": c["name"], "category": "crop", "sell_price": c["sell_price"], "sprite": c["sprite"]}
	for wid in WORKSHOP_ORDER:
		var w: Dictionary = WORKSHOPS[wid]
		if w["product_id"] == item_id:
			return {"id": item_id, "name": w["product_name"], "category": "craft", "sell_price": w["sell_price"], "sprite": w["product_sprite"]}
	if RECIPES.has(item_id):
		var r: Dictionary = RECIPES[item_id]
		return {"id": item_id, "name": r["name"], "category": "dish", "sell_price": r["sell_price"], "sprite": r["sprite"]}
	return {"id": item_id, "name": item_id, "category": "other", "sell_price": 5, "sprite": ""}

static func get_radish_def(radish_id: String) -> Dictionary:
	for r in RADISHES:
		if r["id"] == radish_id:
			return r
	return {}

static func get_all_almanac_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for cid in CROP_ORDER:
		var c: Dictionary = CROPS[cid]
		entries.append({"key": "crop:" + cid, "category": "作物", "name": c["name"], "sprite": c["sprite"], "desc": c["desc"]})
	for wid in WORKSHOP_ORDER:
		var w: Dictionary = WORKSHOPS[wid]
		entries.append({"key": "craft:" + String(w["product_id"]), "category": "工坊", "name": w["product_name"], "sprite": w["product_sprite"], "desc": w["desc"]})
	for rid in RECIPE_ORDER:
		var r: Dictionary = RECIPES[rid]
		entries.append({"key": "dish:" + rid, "category": "佳肴", "name": r["name"], "sprite": r["sprite"], "desc": r["desc"]})
	for did in DECORATION_ORDER:
		var d: Dictionary = DECORATIONS[did]
		entries.append({"key": "deco:" + did, "category": "庭院", "name": d["name"], "sprite": d["sprite"], "desc": d["desc"]})
	for rad in RADISHES:
		entries.append({"key": "radish:" + String(rad["id"]), "category": "萝萝", "name": rad["name"], "sprite": rad["sprite"], "desc": rad["title"] + " · " + rad["perk"]})
	return entries
