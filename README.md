# 桃源深处有人家 · 萝萝山单人版

青绿国风田园经营单人离线游戏，基于 **Godot 4.8-stable**（Vulkan Mobile / OpenGL ES 3）打造的原生安卓应用，零联网权限、本地双备份离线存档，同时保留单文件网页版用于快速预览。

## 安卓下载与安装（Android · arm64 Release）

- **一键直链下载 `.apk`（推荐，无需解压）**：
  👉 **[下载最新安装包 `taoyuan-android.apk`](https://github.com/YiESan829/taoyuan/releases/latest/download/taoyuan-android.apk)**
  （查看全部发布版本：[GitHub Releases](https://github.com/YiESan829/taoyuan/releases)）
- **GitHub Actions 构建产物**：
  👉 **[查看全部自动构建与 APK 产物](https://github.com/YiESan829/taoyuan/actions/workflows/android-apk.yml)**

### 手机安装步骤
1. 在安卓手机浏览器点击上方 **下载最新安装包** 获取 `taoyuan-android.apk`。
2. 点击安装包，按系统提示开启「允许安装未知来源应用」。
3. 安装后即可 **完全离线** 游玩（不申请网络权限，进度保存在本地且切后台自动双备份保存）。

---

## Godot 4.8 安卓原生版亮点（`godot/`）

- **最新引擎 & 精简 Release 体积**：Godot **4.8-stable** `arm64-v8a` 压缩 Release 原生构建，搭配开源 **霞鹜文楷轻便版**（`LXGWWenKaiLite-Medium.ttf`）中文字库。
- **全手绘水彩画卷 + 自定义 GLSL 着色器**：
  - 手绘青绿山水山景、飘动云絮、夜景星光与农舍暖窗、手绘农田与 **10 种蔬菜作物**（含白萝卜、红番茄、紫茄子、朝天椒）、**12 道全手绘水彩农家菜肴**、4 种工坊成品、6 种国风庭院摆件、6 位各具造型的小萝卜人与山门来访食客立绘。
  - `wind_sway.gdshader`（微风摇曳）、`water_ripple.gdshader`（桃溪水波）、`paper_atmosphere.gdshader`（暖宣纸质感）+ `GPUParticles2D` 桃花瓣、炊烟与夜幕萤火虫。
- **安卓原生多点触控与沉浸体验**：
  - 统一手势路由：梯田单指连片滑动播种/浇水/收割，空地单指惯性平移、双指捏合流畅缩放（`0.80x – 1.75x`），防误触。
  - 自动适配挖孔屏/刘海屏安全区，支持安卓系统返回键关闭弹窗/二次确认退出、重开存档二次确认与轻柔触觉震动。
  - 内置程序化 **五声音阶古筝循环背景乐**（`乐`）与独立交互音效（`声`）。
- **深度治愈玩法**：
  - **6 位小萝卜人专属被动**：耕田萝（生长+10%）、掌勺萝（18%双份出锅）、馋嘴萝（食客赏金+10%）、打盹萝（浇水+18%进度）、邮差萝（订单经验+20%）、观花萝（舒适度+15%）。
  - **庭院免费移动**：随时免费挪动已摆放的桃树、凉亭、莲池等摆件。
  - **山中杂记目标**：循环更新的轻松小愿与铜钱经验奖励。

### 本地测试与导出

```bash
# 运行 Godot 4.8 无头引擎单元测试（41 项断言）
godot --headless --path godot --script res://tests/test_game_state.gd

# 刷新资源并验证主场景无头启动
godot --headless --path godot --import
godot --headless --path godot --quit-after 5
```

---

## 轻量网页预览版（`index.html`）

```bash
node --test tests/engine.test.js
node scripts/build.js
```