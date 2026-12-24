class_name GameData
extends RefCounted

const SAVE_VERSION: int = 2
const MAX_OFFLINE_SECONDS: float = 4.0 * 3600.0
const WORKSHOP_MAX_QUEUE: int = 3
const WATER_SPEED_MULTIPLIER: float = 1.65
const DAY_LENGTH_SECONDS: float = 240.0
const COURTYARD_COLS: int = 6
const COURTYARD_ROWS: int = 4

const CROP_ORDER: Array[String] = ["wheat", "cabbage", "rice", "soybean", "sugarcane", "peach"]
const CROPS: Dictionary = {
	"wheat": {
		"id": "wheat", "name": "小麦", "icon": "麦", "grow_time": 12.0,
		"seed_cost": 2, "sell_price": 6, "yield_count": 2, "xp": 4, "unlock_level": 1,
		"sprite": "res://assets/sprites/crop_wheat.png",
		"color": Color("#E2B74B"), "stalk_color": Color("#8CA852"),
		"desc": "金黄饱满，可磨成细腻面粉"
	},
	"cabbage": {
		"id": "cabbage", "name": "小白菜", "icon": "菜", "grow_time": 16.0,
		"seed_cost": 4, "sell_price": 10, "yield_count": 2, "xp": 6, "unlock_level": 1,
		"sprite": "res://assets/sprites/crop_cabbage.png",
		"color": Color("#7BC06B"), "stalk_color": Color("#4E8C44"),
		"desc": "水灵脆嫩，清炒腌渍皆相宜"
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
		"inputs": {"wheat": 2}, "duration": 12.0, "yield_count": 1, "sell_price": 20, "xp": 10,
		"desc": "细细石磨，将小麦碾作雪白面粉"
	},
	"pickle": {
		"id": "pickle", "name": "腌菜缸", "unlock_level": 2, "unlock_cost": 45,
		"product_id": "pickle", "product_name": "酸白菜",
		"inputs": {"cabbage": 2}, "duration": 15.0, "yield_count": 1, "sell_price": 32, "xp": 13,
		"desc": "山泉老卤腌制，酸香开胃"
	},
	"tofu": {
		"id": "tofu", "name": "豆腐坊", "unlock_level": 2, "unlock_cost": 65,
		"product_id": "tofu", "product_name": "嫩豆腐",
		"inputs": {"soybean": 2}, "duration": 18.0, "yield_count": 1, "sell_price": 52, "xp": 18,
		"desc": "石膏慢点，入口如云朵般细嫩"
	},
	"sugar": {
		"id": "sugar", "name": "制糖坊", "unlock_level": 3, "unlock_cost": 110,
		"product_id": "brown_sugar", "product_name": "古法红糖",
		"inputs": {"sugarcane": 2}, "duration": 22.0, "yield_count": 1, "sell_price": 72, "xp": 24,
		"desc": "柴火慢熬甘蔗汁，焦甜暖胃"
	}
}

const RECIPE_ORDER: Array[String] = [
	"stir_fry_cabbage", "flatbread", "egg_fried_rice",
	"mapo_tofu", "sweet_rice_cake", "peach_wine"
]
const RECIPES: Dictionary = {
	"stir_fry_cabbage": {
		"id": "stir_fry_cabbage", "name": "清炒小白菜", "unlock_level": 1,
		"inputs": {"cabbage": 2}, "sell_price": 30, "xp": 12,
		"desc": "脆嫩翠绿，最家常的田园清香"
	},
	"flatbread": {
		"id": "flatbread", "name": "麦香葱油饼", "unlock_level": 1,
		"inputs": {"flour": 1, "wheat": 1}, "sell_price": 38, "xp": 16,
		"desc": "外酥里软，出锅香气飘半山"
	},
	"egg_fried_rice": {
		"id": "egg_fried_rice", "name": "田园菜炒饭", "unlock_level": 2,
		"inputs": {"rice": 2, "cabbage": 1}, "sell_price": 56, "xp": 22,
		"desc": "米粒金黄松散，萝萝最爱吃"
	},
	"mapo_tofu": {
		"id": "mapo_tofu", "name": "山家酸菜豆腐", "unlock_level": 2,
		"inputs": {"tofu": 1, "pickle": 1}, "sell_price": 105, "xp": 34,
		"desc": "鲜酸滚烫，配米饭能吃三大碗"
	},
	"sweet_rice_cake": {
		"id": "sweet_rice_cake", "name": "红糖桂花糕", "unlock_level": 3,
		"inputs": {"rice": 2, "brown_sugar": 1}, "sell_price": 135, "xp": 44,
		"desc": "软糯清甜，点缀秋日桂香"
	},
	"peach_wine": {
		"id": "peach_wine", "name": "十里桃花酿", "unlock_level": 4,
		"inputs": {"peach": 2, "brown_sugar": 1}, "sell_price": 210, "xp": 68,
		"desc": "萝萝山镇山佳酿，清冽回甘"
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
			"山下的客人都惦记咱们的葱油饼呢~"
		]
	},
	{
		"id": "chanzui", "name": "馋嘴萝", "title": "试吃小团子",
		"unlock_level": 2, "unlock_comfort": 35,
		"sprite": "res://assets/sprites/radish_chanzui.png",
		"perk": "山门食客点菜赏金 +10%",
		"lines": [
			"咕噜咕噜…桂花糕什么时候出锅呀？",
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
		return {"id": item_id, "name": c["name"], "category": "crop", "sell_price": c["sell_price"]}
	for wid in WORKSHOP_ORDER:
		var w: Dictionary = WORKSHOPS[wid]
		if w["product_id"] == item_id:
			return {"id": item_id, "name": w["product_name"], "category": "craft", "sell_price": w["sell_price"]}
	if RECIPES.has(item_id):
		var r: Dictionary = RECIPES[item_id]
		return {"id": item_id, "name": r["name"], "category": "dish", "sell_price": r["sell_price"]}
	return {"id": item_id, "name": item_id, "category": "other", "sell_price": 5}

static func get_radish_def(radish_id: String) -> Dictionary:
	for r in RADISHES:
		if r["id"] == radish_id:
			return r
	return {}
