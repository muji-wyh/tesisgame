# 符文圣殿 (Sanctum of Runes)

基于 **Godot 4.7 (GL Compatibility)** 构建的暗黑奇幻三消 × 爬塔肉鸽 Web 游戏，融合《蒙特祖玛的宝藏》的并发自由换位连消与图腾机制、《杀戮尖塔 2》的分支尖塔探索与意图博弈、以及《吸血鬼幸存者》的升级三选一构筑与神话超武进化。

在线试玩：https://gentle-forest-02ff42900.3.azurestaticapps.net/

## 核心特性

- **蒙特祖玛并发三消棋盘**（8×8、5 色符文宝石）：支持特效/下落期间跨列自由并发换位、全局填补时机门控（连消期间空槽稳态悬停便于手动续连击）、4/5/L/T 特殊符石、圣坛双倍共鸣格与连色元素图腾。
- **暗黑尖塔三章探索**：支持滚轮缩放与 2D 拖拽的手绘羊皮纸分支地图、过关回地图三段进度动效（已通关印章 → 红线逐段步进 → 新关卡破锁解锁），涵盖战斗、精英、营火、神谕事件、冥河商贩、秘宝库与章首 Boss。
- **构筑与进化**：4 位暗黑英雄、主动圣痕技能牌、8 组神技 × 8 组圣物及满级神话超武进化、圣殿局外永久升级与无血条不死「试炼」打桩场。

## 目录结构

```text
assets/sanctum/     美术（宝石、英雄、敌人、3D 场景、UI 9-slice、VFX）、暗黑音效/BGM、中文子集字体
scenes/             Godot 主场景与 Web 启动引导场景
scripts/sanctum/    核心逻辑（core/）与战斗/地图/选牌/主控界面（ui/）
tests/              Godot 无头核心与 UI 回归测试 + Web 构建/部署 Node 测试
tools/              Web 打包、回执校验、本地 Brotli 服务器、Azure 部署、字体子集与 Blender 渲染脚本
web/                Web 外壳页面（shell.html）与 Azure Static Web Apps 路由配置
```

## 本地开发与验证

依赖 **Godot 4.7.2**（及匹配的 Web 导出模板）、**Node.js 24+**；重建中文字体子集需 Python `fontTools`。

```powershell
npm ci
npm test           # 导入资源并运行全部 Godot 核心测试 + Node 构建/部署测试
npm run build:web  # 导出单线程 WebGL 2 Brotli 包并生成构建回执
npm run serve:web  # 启动本地预览 http://127.0.0.1:41773/
```

更新任何中文文案后，重建轻量中文字体子集：

```powershell
npm run fonts:build
```

## 部署上线

```powershell
npm run deploy                 # 重新构建、校验回执并发布至 Azure Static Web Apps
npm run deploy -- -SkipBuild   # 仅校验现有构建回执后直接发布
```
