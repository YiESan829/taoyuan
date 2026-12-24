# 桃源深处有人家 · 萝萝山单人版

青绿国风田园经营单人离线游戏，主打 **Godot 4.8-stable 安卓原生版**（Vulkan Mobile / OpenGL ES 3），零联网依赖、本地离线存档，并保留单文件网页版用于快速预览。

## 安卓下载与安装（Android）

- **一键直链下载 `.apk`（推荐）**：
  👉 **[下载最新安装包 `taoyuan-android-debug.apk`](https://github.com/YiESan829/taoyuan/releases/latest/download/taoyuan-android-debug.apk)**
  （查看全部历史版本：[GitHub Releases](https://github.com/YiESan829/taoyuan/releases)）
- **GitHub Actions 构建产物（含每次提交自动打包）**：
  👉 **[最新一次通过的安卓构建（Run #51686693263）](https://github.com/YiESan829/taoyuan/actions/runs/51686693263)** · [查看全部构建记录](https://github.com/YiESan829/taoyuan/actions/workflows/android-apk.yml)

### 手机安装步骤
1. 在安卓手机浏览器点击上方 **下载最新安装包**（如使用 Actions 产物请先解压 `.zip` 取出 `taoyuan-android-debug.apk`）。
2. 点击下载好的 `taoyuan-android-debug.apk`，按系统提示开启「允许安装未知来源应用」。
3. 安装完成后即可 **完全离线** 游玩（应用不申请网络权限，进度保存在本地）。

---

## Godot 4.8 安卓原生版（`godot/`）

### 核心特性
- **最新引擎与原生性能**：基于 **Godot 4.8-stable**（`mobile` Vulkan 渲染管线 + OpenGL ES 3 自动回退），横屏自适应现代安卓全面屏。
- **手绘青绿山水 + 自定义 GLSL 着色器**：
  - 手绘水彩山景底图、农家灶台、水车石磨坊、山门牌坊、六种国风庭院摆件与四款可爱小萝卜人精灵。
  - `wind_sway.gdshader`（桃树/竹林/秋千微风摇曳）、`water_ripple.gdshader`（桃溪水波流动）、`paper_atmosphere.gdshader`（暖宣纸纹理与柔光晕影）。
  - `GPUParticles2D` 桃花瓣飘落、灶台炊烟与夜幕萤火虫，配合 `CanvasModulate` 晨午暮夜光影与石灯夜景发光。
- **安卓触控体验**：
  - 单指在梯田上按住滑动即可连片播种、浇水加速或收割；单指在空地拖动平移视角，双指捏合流畅缩放（`0.82x – 1.70x`）。
  - 内置开源中文字库（`wqy-zenhei.ttc`）与程序化五声音阶古筝/竹磬音效（`AudioManager`），纯离线免网络权限。
  - 切后台或退出自动保存至 `user://save_v1.json`，重开自动结算离线生长（最长 4 小时）。

### 本地测试与导出 APK

```bash
# 运行 Godot 4.8 无头引擎单元测试（31 项断言）
godot --headless --path godot --script res://tests/test_game_state.gd

# 无头导入并导出 Android APK（需安装 Godot 4.8-stable 导出模板与 Android SDK build-tools 36.1.0）
godot --headless --path godot --import
godot --headless --path godot --export-debug "Android" "../build/taoyuan-android-debug.apk"
```

每次推送到 `main` 分支都会通过 GitHub Actions（`.github/workflows/android-apk.yml`）自动跑完 Godot 4.8 单元测试、上传构建产物并更新 `latest` Release 直链安装包。

---

## 轻量网页预览版（`index.html`）

```bash
node --test tests/engine.test.js
node scripts/build.js
```