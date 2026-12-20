# 鸿蒙画图移植（mspaint2ohos）

> 用 ArkUI 在 HarmonyOS 上复刻 **Windows 11 画图（mspaint）** 的外观与交互。

非官方学习研究项目：以原版画图为唯一视觉/交互标准，逐像素对齐 Ribbon 布局、笔刷笔触与下拉面板，探索 ArkUI 在复杂桌面级 UI 上的表达力。与 Microsoft 无任何关联。

## 文档导航

| 页面 | 内容 |
| --- | --- |
| [快速开始](快速开始.md) | 环境要求、克隆、签名、运行、命令行构建 |
| [功能一览](功能一览.md) | Ribbon、9 种笔刷、23 种形状、文字/图片/导出、快捷键 |
| [架构设计](架构设计.md) | 分层规则、目录结构、模块职责、OCP 扩展点 |
| [更新日志](更新日志.md) | 最近改动摘要，完整记录见仓库 `UPDATE.md` |

## 项目状态

- 许可：MIT + NO CLAUDE（MITNC-1.0，SPDX `LicenseRef-MITNC-1.0`）——除 Anthropic 及其关联方外等同 MIT 宽松授权，禁止其抓取/训练/蒸馏/评测本仓库内容
- 目标设备：phone / tablet / 2in1（2in1 体验最接近原版）
- 已完成：基线界面、笔刷体系、形状轮廓与填充、命令栏菜单与快捷键、文字工具、图片打开/导入、保存/另存为/分享、图像属性
- 进行中：Phase 6 选择/剪贴板/图像操作（裁剪、旋转、调整大小）
- 计划中：Phase 7 文件持久化（项目文件、最近使用）、Phase 8 收尾打磨

## 相关链接

- 源码仓库（Gitee 主仓库）：<https://gitee.com/system_administrator/mspaint2ohos>
- 镜像仓库（GitHub）：<https://github.com/WIN2OH/Painter2OH>
- 完整更新记录：仓库根目录 `UPDATE.md`
- 工程说明：仓库根目录 `README.md`

> 本 Wiki 内容由仓库 `docs/` 目录自动发布，**请勿在 Wiki 网页上直接编辑**，改动请提交到 `docs/`。
