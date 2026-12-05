# Win画图 · 鸿蒙版(mspaint2ohos)

> 用 ArkUI 在 HarmonyOS 上复刻 **Windows 11 画图(mspaint)** 的外观与交互。

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](./LICENSE)

非官方学习研究项目:以原版画图为唯一视觉/交互标准,逐像素对齐 Ribbon 布局、笔刷笔触与下拉面板,探索 ArkUI 在复杂桌面级 UI 上的表达力。

## ✨ 功能特性

- **主界面还原**:自绘标题栏(鸿蒙系统 Symbol 窗控按钮)、命令栏、Ribbon 工具带、画布区、状态栏
- **Ribbon 6 档分级折叠**(L0–L5):随窗口宽度自动将各组收为下拉按钮,折叠顺序与原版一致
- **9 种笔刷**:铅笔、毛笔、书写笔、喷枪、蜡笔、记号笔、水彩、油画笔、橡皮;确定性随机(mulberry32)保证撤销重放笔迹一致
- **23 种形状**:矩形/圆角矩形/椭圆/多边形/星形/云朵/心形/各类标注框等,支持:
  - 轮廓宽度 1/3/5/8 px
  - 填充样式:纯色、蜡笔、记号笔、油漆桶、普通画笔、水彩(纹理填充复用笔刷引擎)
  - 形状描边宽独立设置
- **油漆桶填充**(扫描线泛洪)+ **取色器**
- **撤销/重做**:Command 模式命令栈,全量重放保证画布一致
- **缩放 10%–500%**、画布尺寸调整与旋转、经典 20 色调色板、大小/不透明度滑条
- 适配 **phone / tablet / 2in1** 三种设备形态

## 🏗️ 架构

分层规则:**视图只做布局与转发,算法一律下沉 `engine/`。**

```
entry/src/main/ets/
├── model/              # PaintState 单例(@ObservedV2)、StrokeItem 笔画数据模型
├── engine/
│   ├── PaintCommand.ets #   命令基类 + CommandHistory(撤销/重做)
│   ├── commands/        #   铅笔/形状/文字/填充命令
│   ├── render/          #   渲染注册表、9 种笔刷渲染、23 种形状几何、预览层
│   ├── ops/             #   泛洪填充、取色等像素操作
│   └── tools/           #   工具注册表(自由绘制/形状/填充/取色)
└── view/                #   标题栏/命令栏/Ribbon 8 组/画布/状态栏
```

按 OCP/SRP 预留扩展点,新增能力零侵入:

| 想加什么 | 怎么加 |
|---|---|
| 新工具 | 新增 `engine/tools/XxxTool.ets` + `AllTools` 一行注册 |
| 新笔刷渲染 | `BrushStrokes` 增函数 + `RendererRegistry` 一行注册 |
| 新可撤销操作 | 实现 `PaintCommand.apply/revert`,不改命令栈 |
| 新 Ribbon 组 | `view/ribbon/groups/` 新文件 + `PaintRibbon` 一行 |

## 🚀 快速开始

**环境要求**:DevEco Studio(API 26,HarmonyOS SDK)、HarmonyOS 模拟器或真机

1. 克隆仓库:`git clone https://gitee.com/system_administrator/mspaint2ohos.git`
2. DevEco Studio 打开工程,等待 Sync 完成
3. 配置签名(File → Project Structure → Signing Configs,可用自动签名)
4. 运行到模拟器 / 真机;2in1 设备体验最接近原版

命令行构建(示例):

```bash
hvigorw assembleHap --mode module -p product=default
```

## 🗺️ 路线图

- [x] Phase 0–1 基线界面 + OCP/SRP 重构(行为等价回归验证)
- [x] Phase 2 笔刷体系(9 种笔刷 + 画笔下拉预览)
- [x] Phase 3 形状轮廓/填充/大小(bindPopup 三下拉 + 纹理填充)
- [ ] Phase 4 命令栏菜单 + 快捷键
- [ ] Phase 5 文字工具
- [ ] Phase 6 选择/剪贴板/图像操作
- [ ] Phase 7 文件持久化
- [ ] Phase 8 收尾打磨

## 📄 许可证

[MIT](./LICENSE)

本项目为非官方学习交流作品,与 Microsoft 无任何关联。Windows、Microsoft Paint 为 Microsoft 的产品,界面中的图标资源提取自原版画图,仅用于复刻研究;如有侵权,请联系删除。
