# 桃源深处有人家 · 萝萝山单人版

青绿国风田园经营单人离线游戏，基于 **Godot 4.8-stable**（Vulkan Mobile / OpenGL ES 3）打造的原生安卓应用，离线优先、本地双备份存档 + 剪贴板存档码迁移、内置一键检查更新，同时保留单文件网页版用于快速预览。

## 安卓下载与安装（Android · arm64 Release）

- **一键直链下载 `.apk`（推荐，无需解压）**：
  👉 **[下载最新安装包 `taoyuan-android.apk`](https://github.com/YiESan829/taoyuan/releases/latest/download/taoyuan-android.apk)**
  （查看全部发布版本：[GitHub Releases](https://github.com/YiESan829/taoyuan/releases)）
- **GitHub Actions 构建产物**：
  👉 **[查看全部自动构建与 APK 产物](https://github.com/YiESan829/taoyuan/actions/workflows/android-apk.yml)**

### 手机安装与后续更新
1. 在安卓手机浏览器点击上方 **下载最新安装包** 获取 `taoyuan-android.apk`。
2. 点击安装包，按系统提示开启「允许安装未知来源应用」。
3. 安装后即可 **完全离线** 游玩（进度自动本地双备份，可在「手记」中一键复制/恢复 `TY1:` 存档码）。
4. **应用内一键更新（v1.3.0+）**：联网打开游戏会自动静默检查新版本，也可在右上角「手记」手动点击 **检查更新 / 下载新版**；自 v1.3.0 起已启用永久固定签名密钥，后续直接覆盖安装即可保留全部进度。

---

## Godot 4.8 安卓原生版亮点（`godot/`）

- **最新引擎 & 应用内更新**：Godot **4.8-stable** `arm64-v8a` 压缩 Release 原生构建，内置开源 **霞鹜文楷轻便版**（`LXGWWenKaiLite-Medium.ttf`）中文字库；内置轻量化 `UpdateManager`（直连 GitHub Release `version.json`，断网零打扰）与固定签名覆盖升级。
- **全手绘水彩画卷 + 天气循环 + 自定义 GLSL 着色器**：
  - 手绘青绿山水山景、飘动云絮、夜景星光与农舍暖窗、手绘农田与 **10 种蔬菜作物**（含白萝卜、红番茄、紫茄子、朝天椒）、**12 道全手绘水彩农家菜肴**、4 种工坊成品、6 种国风庭院摆件、6 位各具造型的小萝卜人与山门来访食客立绘。
  - **山间天气循环**：`晴空微风`、`山间细雨`（细雨粒子 + 农田自动浇水）、`十里花风`（满屏飘飞桃花瓣），搭配 `wind_sway.gdshader`、`water_ripple.gdshader`、`paper_atmosphere.gdshader` 与夜幕萤火虫。
- **安卓原生多点触控与沉浸体验**：
  - 统一手势路由：梯田单指连片滑动播种/浇水/收割，空地单指惯性平移、双指捏合流畅缩放（`0.80x – 1.75x`），防误触。
  - 自动适配挖孔屏/刘海屏安全区，支持安卓系统返回键关闭弹窗/二次确认退出、重开存档二次确认与轻柔触觉震动。
  - 内置程序化 **五声音阶古筝循环背景乐**（`乐`）与独立交互音效（`声`）。
- **深度治愈玩法与便捷操作**：
  - **38 项手绘「桃源图鉴」**：在仓房中收集全部蔬菜、工坊成品、佳肴、庭院摆件与小萝卜人，首次解锁可领 `+20文 / +10经验`。
  - **6 位小萝卜人专属被动 & 主动帮忙**：耕田萝（生长+10%，还会主动巡田帮旱地自动浇水！）、掌勺萝（18%双份出锅）、馋嘴萝（食客赏金+10%）、打盹萝（浇水+18%进度）、邮差萝（订单经验+20%）、观花萝（舒适度+15%）。
  - **顺手快捷操作**：订单/食客缺菜时一键 **「去下厨」** 直达厨房、工坊一键 **「排满」**、庭院摆件免费移动与 `TY1:` 剪贴板存档备份/恢复。

### 本地测试与导出

```bash
# 运行 Godot 4.8 无头引擎单元测试（113 项断言）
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