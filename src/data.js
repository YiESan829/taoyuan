(function (root) {
  'use strict';

  const CROPS = {
    wheat: {
      id: 'wheat',
      name: '小麦',
      icon: '🌾',
      growTime: 12,
      seedCost: 2,
      sellPrice: 6,
      yieldCount: 2,
      xp: 4,
      unlockLevel: 1,
      color: '#E2B74B',
      stalkColor: '#8CA852',
      desc: '金黄饱满，可磨成细腻面粉'
    },
    cabbage: {
      id: 'cabbage',
      name: '小白菜',
      icon: '🥬',
      growTime: 16,
      seedCost: 4,
      sellPrice: 10,
      yieldCount: 2,
      xp: 6,
      unlockLevel: 1,
      color: '#7BC06B',
      stalkColor: '#4E8C44',
      desc: '水灵脆嫩，清炒腌渍皆相宜'
    },
    rice: {
      id: 'rice',
      name: '水稻',
      icon: '🌾',
      growTime: 22,
      seedCost: 6,
      sellPrice: 15,
      yieldCount: 2,
      xp: 9,
      unlockLevel: 2,
      color: '#DFCA6E',
      stalkColor: '#6D9E4C',
      desc: '山泉灌溉，煮饭米香四溢'
    },
    soybean: {
      id: 'soybean',
      name: '黄豆',
      icon: '🫘',
      growTime: 26,
      seedCost: 8,
      sellPrice: 19,
      yieldCount: 2,
      xp: 12,
      unlockLevel: 2,
      color: '#C8A858',
      stalkColor: '#5B8D47',
      desc: '粒大油润，点浆做豆腐的上品'
    },
    sugarcane: {
      id: 'sugarcane',
      name: '甘蔗',
      icon: '🎋',
      growTime: 34,
      seedCost: 12,
      sellPrice: 28,
      yieldCount: 2,
      xp: 16,
      unlockLevel: 3,
      color: '#73AC5E',
      stalkColor: '#497A3E',
      desc: '清甜多汁，熬煮古法红糖'
    },
    peach: {
      id: 'peach',
      name: '仙桃',
      icon: '🍑',
      growTime: 46,
      seedCost: 18,
      sellPrice: 44,
      yieldCount: 2,
      xp: 24,
      unlockLevel: 4,
      color: '#F2939B',
      stalkColor: '#7A5448',
      desc: '萝萝山灵果，可酿十里桃花酿'
    }
  };

  const CROP_ORDER = ['wheat', 'cabbage', 'rice', 'soybean', 'sugarcane', 'peach'];

  const WORKSHOPS = {
    mill: {
      id: 'mill',
      name: '石磨坊',
      icon: '⚙️',
      unlockLevel: 1,
      unlockCost: 0,
      productId: 'flour',
      productName: '面粉',
      productIcon: '🥟',
      inputs: { wheat: 2 },
      duration: 12,
      yieldCount: 1,
      sellPrice: 20,
      xp: 10,
      desc: '细细石磨，将小麦碾作雪白面粉'
    },
    pickle: {
      id: 'pickle',
      name: '腌菜缸',
      icon: '🏺',
      unlockLevel: 2,
      unlockCost: 45,
      productId: 'pickle',
      productName: '酸白菜',
      productIcon: '🥗',
      inputs: { cabbage: 2 },
      duration: 15,
      yieldCount: 1,
      sellPrice: 32,
      xp: 13,
      desc: '山泉老卤腌制，酸香开胃'
    },
    tofu: {
      id: 'tofu',
      name: '豆腐坊',
      icon: '🧈',
      unlockLevel: 2,
      unlockCost: 65,
      productId: 'tofu',
      productName: '嫩豆腐',
      productIcon: '🧈',
      inputs: { soybean: 2 },
      duration: 18,
      yieldCount: 1,
      sellPrice: 52,
      xp: 18,
      desc: '石膏慢点，入口如云朵般细嫩'
    },
    sugar: {
      id: 'sugar',
      name: '制糖坊',
      icon: '🍯',
      unlockLevel: 3,
      unlockCost: 110,
      productId: 'brown_sugar',
      productName: '古法红糖',
      productIcon: '🍯',
      inputs: { sugarcane: 2 },
      duration: 22,
      yieldCount: 1,
      sellPrice: 72,
      xp: 24,
      desc: '柴火慢熬甘蔗汁，焦甜暖胃'
    }
  };

  const WORKSHOP_ORDER = ['mill', 'pickle', 'tofu', 'sugar'];

  const RECIPES = {
    stir_fry_cabbage: {
      id: 'stir_fry_cabbage',
      name: '清炒小白菜',
      icon: '🥬',
      unlockLevel: 1,
      inputs: { cabbage: 2 },
      sellPrice: 30,
      xp: 12,
      desc: '脆嫩翠绿，最家常的田园清香'
    },
    flatbread: {
      id: 'flatbread',
      name: '麦香葱油饼',
      icon: '🫓',
      unlockLevel: 1,
      inputs: { flour: 1, wheat: 1 },
      sellPrice: 38,
      xp: 16,
      desc: '外酥里软，出锅香气飘半山'
    },
    egg_fried_rice: {
      id: 'egg_fried_rice',
      name: '田园菜炒饭',
      icon: '🍛',
      unlockLevel: 2,
      inputs: { rice: 2, cabbage: 1 },
      sellPrice: 56,
      xp: 22,
      desc: '米粒金黄松散，萝萝最爱吃'
    },
    mapo_tofu: {
      id: 'mapo_tofu',
      name: '山家酸菜豆腐',
      icon: '🍲',
      unlockLevel: 2,
      inputs: { tofu: 1, pickle: 1 },
      sellPrice: 105,
      xp: 34,
      desc: '鲜酸滚烫，配米饭能吃三大碗'
    },
    sweet_rice_cake: {
      id: 'sweet_rice_cake',
      name: '红糖桂花糕',
      icon: '🍡',
      unlockLevel: 3,
      inputs: { rice: 2, brown_sugar: 1 },
      sellPrice: 135,
      xp: 44,
      desc: '软糯清甜，点缀秋日桂香'
    },
    peach_wine: {
      id: 'peach_wine',
      name: '十里桃花酿',
      icon: '🍶',
      unlockLevel: 4,
      inputs: { peach: 2, brown_sugar: 1 },
      sellPrice: 210,
      xp: 68,
      desc: '萝萝山镇山佳酿，清冽回甘'
    }
  };

  const RECIPE_ORDER = [
    'stir_fry_cabbage',
    'flatbread',
    'egg_fried_rice',
    'mapo_tofu',
    'sweet_rice_cake',
    'peach_wine'
  ];

  const DECORATIONS = {
    peach_tree: {
      id: 'peach_tree',
      name: '夭夭桃树',
      icon: '🌸',
      cost: 40,
      comfort: 15,
      unlockLevel: 1,
      desc: '春风吹过，枝头落英缤纷'
    },
    bamboo: {
      id: 'bamboo',
      name: '清风翠竹',
      icon: '🎋',
      cost: 35,
      comfort: 12,
      unlockLevel: 1,
      desc: '竹影摇曳，山间清雅之致'
    },
    stone_lantern: {
      id: 'stone_lantern',
      name: '青苔石灯',
      icon: '🏮',
      cost: 50,
      comfort: 18,
      unlockLevel: 1,
      desc: '入夜点亮暖黄烛火，照亮石阶'
    },
    red_lantern: {
      id: 'red_lantern',
      name: '朱红灯架',
      icon: '🧧',
      cost: 70,
      comfort: 24,
      unlockLevel: 2,
      desc: '暖意融融，庭院更有烟火气'
    },
    lotus_pond: {
      id: 'lotus_pond',
      name: '荷风莲池',
      icon: '🪷',
      cost: 115,
      comfort: 38,
      unlockLevel: 2,
      desc: '碧叶浮水，红莲初绽引锦鲤'
    },
    swing: {
      id: 'swing',
      name: '桃木秋千',
      icon: '🪵',
      cost: 145,
      comfort: 48,
      unlockLevel: 3,
      desc: '小萝卜人最爱在此荡悠悠'
    },
    pavilion: {
      id: 'pavilion',
      name: '青瓦凉亭',
      icon: '🏯',
      cost: 220,
      comfort: 75,
      unlockLevel: 4,
      desc: '倚栏烹茶，静赏云海青山'
    }
  };

  const DECORATION_ORDER = [
    'peach_tree',
    'bamboo',
    'stone_lantern',
    'red_lantern',
    'lotus_pond',
    'swing',
    'pavilion'
  ];

  const RADISHES = [
    {
      id: 'gengtian',
      name: '耕田萝',
      title: '梯田小能手',
      unlockLevel: 1,
      unlockComfort: 0,
      accessory: 'straw_hat',
      cheekColor: '#F29A9A',
      lines: [
        '哼哧哼哧，今天的泥土真松软萝卜~',
        '浇过山泉水的庄稼长得飞快哦！',
        '麦穗黄澄澄的，看着就开心萝卜~',
        '丰收之后能多吃两个葱油饼吗？'
      ]
    },
    {
      id: 'zuofan',
      name: '掌勺萝',
      title: '农家小厨神',
      unlockLevel: 1,
      unlockComfort: 0,
      accessory: 'chef_band',
      cheekColor: '#F59E8E',
      lines: [
        '灶火旺旺的，快来做道拿手好菜吧！',
        '闻到香味了吗？那是桃源的烟火气~',
        '柴火慢炖，心急可吃不到热豆腐萝卜！',
        '山下的客人都惦记咱们的葱油饼呢~'
      ]
    },
    {
      id: 'chanzui',
      name: '馋嘴萝',
      title: '试吃小团子',
      unlockLevel: 2,
      unlockComfort: 35,
      accessory: 'bib',
      cheekColor: '#F78DA7',
      lines: [
        '咕噜咕噜…桂花糕什么时候出锅呀？',
        '我只是帮忙闻一闻香不香，才没偷吃！',
        '酸菜豆腐汤配大米饭，天下第一萝卜~',
        '听说桃花酿甜甜的，能尝一小滴吗？'
      ]
    },
    {
      id: 'dadun',
      name: '打盹萝',
      title: '午睡鉴赏家',
      unlockLevel: 3,
      unlockComfort: 75,
      accessory: 'leaf_cap',
      cheekColor: '#F3A6A0',
      lines: [
        '呼噜…桃树荫下最适合晒太阳了…',
        '云朵飘得好慢呀，我们也慢一点吧~',
        '别叫我，我正在梦里帮大家收庄稼萝卜…',
        '山风轻轻吹，叶子都跟着摇晃呢~'
      ]
    },
    {
      id: 'banyun',
      name: '邮差萝',
      title: '蒲公英跑腿',
      unlockLevel: 4,
      unlockComfort: 120,
      accessory: 'scarf',
      cheekColor: '#F49992',
      lines: [
        '山下的蒲公英订单我都背上来啦！',
        '货郎叔叔夸咱们萝萝山越来越热闹啦~',
        '风吹蒲公英，好运飘满整座山头！',
        '背篓虽小，装着满满的桃源心意萝卜~'
      ]
    },
    {
      id: 'guanhua',
      name: '观花萝',
      title: '赏景小雅士',
      unlockLevel: 5,
      unlockComfort: 180,
      accessory: 'flower',
      cheekColor: '#F69AB3',
      lines: [
        '一片桃花瓣正好落在我头顶叶子上啦~',
        '有山有水有良田，真是好桃源！',
        '夜里石灯亮起来的时候，庭院最温柔啦~',
        '在凉亭里听风看雨，一待就是半天萝卜~'
      ]
    }
  ];

  const VILLAGERS = [
    { id: 'zhu', name: '朱敬儒', role: '山脚教书先生', greeting: '清风徐来，特来求购些山间鲜物。' },
    { id: 'huolang', name: '货郎', role: '摇鼓走村货郎', greeting: '叮咚叮咚！山下乡亲都抢着要萝萝山的特产！' },
    { id: 'chunhua', name: '春花', role: '桃溪绣娘', greeting: '忙完针线活，最想尝一口山上的热饭菜。' },
    { id: 'zhang', name: '张大爷', role: '江畔老渔翁', greeting: '刚收了渔网，换点山货回家下酒喽！' },
    { id: 'xiaoyu', name: '小渔', role: '采药童子', greeting: '顺路采药经过，师父托我带些桃源点心回去！' },
    { id: 'jushi', name: '青溪居士', role: '云游琴客', greeting: '闻得桃花与炊烟之香，不请自来叨扰一顿。' }
  ];

  const PLOT_UNLOCK_COSTS = [
    0, 0, 0, 0, 0, 0, // plots 0-5 unlocked at start
    30, 55, 85, 120, 170, 230 // plots 6-11 unlockable
  ];

  const PLOT_UNLOCK_LEVELS = [
    1, 1, 1, 1, 1, 1,
    1, 2, 2, 3, 4, 5
  ];

  // XP required to reach level (index = level - 1)
  const LEVEL_XP = [0, 55, 140, 270, 450, 700, 1020, 1450];
  const LEVEL_REWARDS = [0, 40, 70, 110, 160, 220, 300, 420];

  const COURTYARD_COLS = 6;
  const COURTYARD_ROWS = 4;

  // Build unified item registry for warehouse display & order generation
  const ITEMS = {};
  CROP_ORDER.forEach(function (id) {
    const c = CROPS[id];
    ITEMS[id] = { id: c.id, name: c.name, icon: c.icon, category: 'crop', sellPrice: c.sellPrice, unlockLevel: c.unlockLevel };
  });
  WORKSHOP_ORDER.forEach(function (wid) {
    const w = WORKSHOPS[wid];
    ITEMS[w.productId] = {
      id: w.productId,
      name: w.productName,
      icon: w.productIcon,
      category: 'craft',
      sellPrice: w.sellPrice,
      unlockLevel: w.unlockLevel
    };
  });
  RECIPE_ORDER.forEach(function (rid) {
    const r = RECIPES[rid];
    ITEMS[rid] = { id: r.id, name: r.name, icon: r.icon, category: 'dish', sellPrice: r.sellPrice, unlockLevel: r.unlockLevel };
  });

  const DATA = {
    CROPS: CROPS,
    CROP_ORDER: CROP_ORDER,
    WORKSHOPS: WORKSHOPS,
    WORKSHOP_ORDER: WORKSHOP_ORDER,
    RECIPES: RECIPES,
    RECIPE_ORDER: RECIPE_ORDER,
    DECORATIONS: DECORATIONS,
    DECORATION_ORDER: DECORATION_ORDER,
    RADISHES: RADISHES,
    VILLAGERS: VILLAGERS,
    PLOT_UNLOCK_COSTS: PLOT_UNLOCK_COSTS,
    PLOT_UNLOCK_LEVELS: PLOT_UNLOCK_LEVELS,
    LEVEL_XP: LEVEL_XP,
    LEVEL_REWARDS: LEVEL_REWARDS,
    COURTYARD_COLS: COURTYARD_COLS,
    COURTYARD_ROWS: COURTYARD_ROWS,
    ITEMS: ITEMS,
    MAX_OFFLINE_SECONDS: 4 * 3600,
    WORKSHOP_MAX_QUEUE: 3,
    WATER_SPEED_MULTIPLIER: 1.65,
    DAY_LENGTH_SECONDS: 240
  };

  if (typeof module !== 'undefined' && module.exports) {
    module.exports = DATA;
  }
  root.TaoyuanData = DATA;
})(typeof globalThis !== 'undefined' ? globalThis : window);
