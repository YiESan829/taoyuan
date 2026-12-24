# 桃源深处有人家 · 萝萝山单人版

青绿国风田园经营单人离线游戏，主打 **Godot 4.8-stable 安卓原生版**（Vulkan Mobile / OpenGL ES 3），零联网依赖、本地离线存档，并保留单文件网页版用于快速预览。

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

每次推送都会通过 GitHub Actions（`.github/workflows/android-apk.yml`）自动跑完 Godot 4.8 单元测试并构建可下载安装的 `taoyuan-android-debug.apk` 制品。

---

## 轻量网页预览版（`index.html`）

```bash
node --test tests/engine.test.js
node scripts/build.js
```