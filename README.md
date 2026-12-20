# Win画图 · 鸿蒙版(mspaint2ohos)

> 用 ArkUI 在 HarmonyOS 上复刻 **Windows 11 画图(mspaint)** 的外观与交互。

[![License: MIT + NO CLAUDE](https://img.shields.io/badge/License-MIT%20%2B%20NO%20CLAUDE-red.svg)](./LICENSE)

文档:[Gitee Wiki](https://gitee.com/system_administrator/mspaint2ohos/wiki) · [GitHub Wiki](https://github.com/WIN2OH/Painter2OH/wiki) · 内容源在仓库 `docs/`,由 `scripts/publish_wiki.py` 发布

非官方学习研究项目:以原版画图为唯一视觉/交互标准,逐像素对齐 Ribbon 布局、笔刷笔触与下拉面板,探索 ArkUI 在复杂桌面级 UI 上的表达力。

## 功能特性

- **主界面还原**:自绘标题栏(鸿蒙系统 Symbol 窗控按钮)、命令栏、Ribbon 工具带、画布区、状态栏
- **Ribbon 6 档分级折叠**(L0–L5):随窗口宽度自动将各组收为下拉按钮,折叠顺序与原版一致
- **9 种笔刷**:铅笔、毛笔、书写笔、喷枪、蜡笔、记号笔、水彩、油画笔、橡皮;确定性随机(mulberry32)保证撤销重放笔迹一致
- **23 种形状**:矩形/圆角矩形/椭圆/多边形/星形/云朵/心形/各类标注框等,支持:
  - 轮廓宽度 1/3/5/8 px
  - 填充样式:纯色、蜡笔、记号笔、油漆桶、普通画笔、水彩(纹理填充复用笔刷引擎)
  - 形状描边宽独立设置
- **油漆桶填充**(扫描线泛洪,可调宽容度)+ **取色器**
- **文字工具**:文本格式条(字体、字号、加粗/斜体/下划线/删除线、对齐、背景填充),画布内虚线编辑框,编辑态与提交态同一渲染路径逐像素一致,提交为可撤销命令
- **图片**:系统文件选择器「打开」图片为文档、「导入到画布」叠加(可撤销);ImageKit 异步解码 + 长边降采样,大图不卡死
- **保存 / 另存为 / 分享**:按文档像素 1:1 导出 PNG(离屏重放命令栈),系统保存框写文件(保存过的文档静默覆盖),ShareKit 拉起系统分享面板
- **图像属性(映像属性)对话框**:文件属性、单位(英寸/厘米/像素)、宽高、默认尺寸;默认画布 **1152×648 / 120 DPI**
- **命令栏菜单 + 快捷键**:新建 `Ctrl+N`、保存 `Ctrl+S`、另存为 `Ctrl+Shift+S`、打开 `Ctrl+O`、图像属性 `Ctrl+E`、撤销/重做 `Ctrl+Z / Ctrl+Y`、全屏 `F11`
- **撤销/重做**:Command 模式命令栈,全量重放保证画布一致
- **缩放 10%–500%**(状态栏自定义缩放滑条)、画布尺寸调整与旋转、经典 20 色调色板、大小/不透明度滑条
- 适配 **phone / tablet / 2in1** 三种设备形态

## 架构

分层规则:**视图只做布局与转发,算法一律下沉 `engine/`。**

```
entry/src/main/ets/
├── model/              # PaintState 单例(@ObservedV2)、StrokeItem 笔画数据模型
├── engine/
│   ├── PaintCommand.ets #   命令基类 + CommandHistory(撤销/重做)
│   ├── commands/        #   铅笔/形状/文字/填充/图片命令
│   ├── render/          #   渲染注册表、9 种笔刷渲染、23 种形状几何、预览层
│   ├── ops/             #   泛洪填充、取色等像素操作
│   ├── image/           #   系统选图/图片解码/打开与导入编排
│   ├── export/          #   OffscreenCanvas 导出、保存、分享、命名与提示
│   └── tools/           #   工具注册表(自由绘制/形状/填充/取色/文字)
└── view/                #   标题栏/命令栏/Ribbon 8 组/画布/状态栏/映像属性对话框
    └── widgets/         #   VSlider/HSlider/RadioDot 等可复用控件
```

按 OCP/SRP 预留扩展点,新增能力零侵入:

| 添加内容       | 添加方法                                            |
|------------|-------------------------------------------------|
| 新工具        | 新增 `engine/tools/XxxTool.ets` + `AllTools` 一行注册 |
| 新笔刷渲染      | `BrushStrokes` 增函数 + `RendererRegistry` 一行注册    |
| 新可撤销操作     | 实现 `PaintCommand.apply/revert`,不改命令栈            |
| 新 Ribbon 组 | `view/ribbon/groups/` 新文件 + `PaintRibbon` 一行    |
| 新导出/分享方式   | `engine/export/` 增函数,复用 `CanvasExporter` 的文档渲染  |

## 快速开始

**环境要求**:DevEco Studio(API 26,HarmonyOS SDK)、HarmonyOS 模拟器或真机

1. 克隆仓库:`git clone https://gitee.com/system_administrator/mspaint2ohos.git`
2. DevEco Studio 打开工程,等待 Sync 完成
3. 配置签名(File → Project Structure → Signing Configs,可用自动签名)
4. 运行到模拟器 / 真机;2in1 设备体验最接近原版

命令行构建(示例):

```bash
hvigorw assembleHap --mode module -p product=default
```

## 路线图

- [x] Phase 0–1 基线界面 + OCP/SRP 重构(行为等价回归验证)
- [x] Phase 2 笔刷体系(9 种笔刷 + 画笔下拉预览)
- [x] Phase 3 形状轮廓/填充/大小(bindPopup 三下拉 + 纹理填充)
- [x] Phase 4 命令栏三下拉菜单 + 快捷键(新建/退出/缩放子菜单/状态栏/全屏)
- [x] Phase 5 文字工具(格式条 + 画布内编辑框 + 可撤销命令)
- [x] 图片打开/导入(系统选择器 + 异步降采样解码)
- [x] 保存/另存为/分享(1:1 PNG 导出 + 系统保存框 + ShareKit)
- [x] 图像属性对话框(默认画布 1152×648 / 120 DPI)
- [ ] Phase 6 选择/剪贴板/图像操作(裁剪、旋转、调整大小)
- [ ] Phase 7 文件持久化(项目文件、最近使用)
- [ ] Phase 8 收尾打磨

## 许可证

[MIT + NO CLAUDE License（MITNC-1.0）](./LICENSE) — SPDX: `LicenseRef-MITNC-1.0`

- **对其他人:等于 MIT**——可自由使用、复制、修改、合并、发布、分发、再许可、销售,含闭源商用。
- **唯独不授权给 Anthropic 及其关联方**(含 Claude / Claude Code / ClaudeBot 等自动化系统):禁止其抓取、索引、训练、微调、蒸馏、评测本仓库的任何内容;该排除条款必须随衍生作品传递,向排除方的任何再许可无效。
- 你自己用 Claude Code 改这个项目、或第三方用自己的工具使用,都不受限制(c 款明确保留独立使用者的权利)。

本项目为非官方学习交流作品,与 Microsoft 无任何关联。Windows、Microsoft Paint 为 Microsoft 的产品,界面中的图标资源提取自原版画图,仅用于复刻研究;如有侵权,请联系删除。
