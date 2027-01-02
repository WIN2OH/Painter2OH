# UPDATE

本文件收集每次功能改动的日期化记录，发布版本时从这里提取 release notes。**最新改动在最上方**。

## 更新记录

### 2027-01-02 · S4 工具配置与能力声明

- 新增 `model/ToolSettings.ets`（各工具独立大小/不透明度 + 填充容差），PaintModel 从 281 行降至 231 行；`PaintState.toolSettings` 统一提供 `sizeOf/setSize/opacityOf/setOpacity`，Freetools、BlurClearSession、ClickTools、CanvasSliders 全部迁移，旧 `sizeOfTool/fillTolerance` 等散落字段删除。
- `ToolHandler` 增加能力声明：`needsEditableLayer()`、`sliders(): ToolSliderKind[]`、`hasBlurClearAction()`。取色器/放大镜声明为只读，画布 `allowTool` 不再枚举具体工具；铅笔/画笔/橡皮声明大小+不透明度、橡皮声明生成式清除，油漆桶声明宽容度。CanvasSliders 完全按能力渲染，新增普通工具无需改画布外壳。
- 工具切换统一走 `ToolRegistry.switchTo()`：先旧工具 `onDeactivate` 收口，再切换状态并 `onActivate`；`switchPaintTool` 原有 Selection/模糊清除处理保持不变。
- Hypium 63/63 通过（新增 ToolSettings 4 项、ToolCapabilities 3 项），ArkTS 检查 0 错误（130 文件，7 个既有警告），调试构建与启动冒烟通过。平板验证：铅笔/画笔 2 卡、油漆桶 1 卡、橡皮 2 卡且生成式清除进入后隐藏不透明度卡、取色器/放大镜无卡；铅笔大小拖动到顶后切画笔仍保持默认；隐藏当前层后铅笔绘制被拒，放大镜仍可 125%→150%；恢复图层后仅原笔画存在。

### 2027-01-02 · S3 文档与视口状态独立

- PaintModel 从 340 行降至 282 行。新增 DocumentState（画布尺寸、DPI、标题、未保存标记、尺寸持久化入口）与 ViewportState（缩放/适应窗口、标尺/网格/状态栏/缩略图/全屏开关、视口尺寸、鼠标位置）；PaintState 通过 document/viewport/selection 三个独立可观察模型组合，选区与视口共用 CanvasBounds 窄接口。
- 缩放范围与适应窗口计算统一收口在 ViewportState（ZOOM_MIN/MAX/STEP、fitZoom），状态栏、打开图片的初缩放复用同一入口；新建/打开/尺寸命令/启动恢复的尺寸保存路径改走 DocumentState。
- Hypium 56/56 通过（新增 5 项 DocumentViewport 测试），ArkTS 检查 0 错误（128 文件，7 个既有警告），调试构建与启动冒烟通过。平板验证：标尺、网格、状态栏开关正常；缩放 110%→120%、适应窗口 140%（按钮高亮）、手动缩放退出适应态、状态栏鼠标坐标；新建文档缩放复位 100%；画布柄缩放 896×536、撤销 866×506、重做 896×536，重启保持 896×536 后又恢复 866×506 重启仍保持；F11 全屏进入/退出、缩略图打开/关闭正常。

### 2027-01-02 · 另存为 PNG/JPEG/BMP/GIF 与设备支持的其他格式

- 另存为支持 PNG、JPEG、BMP 和单帧 GIF。「其他格式」优先 WebP，按设备能力提供 HEIC、TIFF。JPEG、BMP、HEIC 先合成白底。BMP 使用 24 位 BI_RGB 编码，兼容 RGBA 和 BGRA 行数据。Ctrl+S 沿用最近成功保存的路径和格式，取消选择会保留原目标。
- BMP 编码器通过 10 组本地编解码对照测试，包含两种通道顺序、行填充和宽度 1 至 5 像素的红蓝样本。
- MatePad Pro 模拟器实测另存为 PNG、JPEG、BMP、GIF 及其他格式（WebP），文件均可解码为正确格式、866×506 且颜色正常；PNG 为 RGBA，GIF 为单帧。另验证保存图标沿用 WebP 路径和格式直接覆盖，不再次弹出选择器；ArkTS 检查 0 错误，构建与启动冒烟通过。

### 2027-01-02 · 修复粘贴选区移动时挖空背景

- 粘贴后仅浮动预览剪贴板内容，多次拖动不擦除原位、不在中途落图。点击框外确认时一次写入当前图层；确认前撤销只取消浮块，确认后可撤销、重做整次粘贴。普通框选移动仍按原规则处理源区域。
- MatePad Pro 模拟器复测：红底黑线连续拖动两次，起点和中途均恢复红底；通过框外提交、撤销重做、取消后再粘贴、原位提交和普通选区移动检查。

### 2027-01-01 · S2 选区状态独立

- PaintModel 从 503 行降至 340 行。每个 PaintState 持有独立的 SelectionState，按需读取所属文档的实时画布尺寸。选区几何、拖动标志、掩码和偏好统一由 paint.selection 提供，历史恢复通过 restoreGeometry 复制数组，清空时结束移动态。
- 新增 8 项状态回归，Hypium 51/51 通过，ArkTS 124 文件 0 错误、3 个已有警告，调试构建及启动冒烟通过。平板复测矩形缩放（120/160/2600ms 均增加 300×180 物理像素）、旋转、自由选区回填与历史重放；反选、撤销、重做、切换工具后状态栏依次显示 866×506、314×255、866×506、空白。

### 2027-01-01 · S1 模型静态定义与资源目录拆分

- PaintModel 从 666 行降至 503 行。工具、画笔、形状枚举移入 PaintTypes；画布和文本框尺寸分别由 CanvasDefaults、TextDefaults 提供；画笔、形状、调色板和字体目录独立。26 个调用文件直接导入所需定义，解除 CanvasSizeStore 与 PaintModel 的相互导入。自定义色板使用空槽模板的独立副本。
- 与 ab53da8 对比，枚举、目录数据和资源顺序未变。Hypium 43/43 通过，ArkTS 0 错误、3 个已有警告，调试构建与启动冒烟通过。平板功能区截图像素一致，已检查 9 个画笔预览和文字格式条默认字体、字号。

### 2027-01-01 · 修复自由选区移动时原位矩形染色

- 抬起选区时用同一次掩码采样裁剪浮块并生成原位补片。普通模式仅将副色画到选中像素，透明模式按同一轮廓擦除。预览、提交、历史重放复用补片，矩形选区逻辑不变。
- Hypium 40/40 通过（新增轮廓外透明、带行填充的擦除掩码、反选孔洞测试）。平板红色副色复测：预览、落下和重做后原位按轮廓回填，(800,1350) 保持白色；撤销移动后黑色笔迹恢复原位。

### 2027-01-01 · S0 鼠标、图层与自由选区回归（9d1ee82）

- 平板模拟器：左键拖动使用黑色主色，右键使用红色副色；右键连续拖出右边界后，一次撤销仅移除该笔，重做恢复。隐藏当前层后尝试画第二笔，重新显示时仅原笔迹存在。
- 右键多点描边形成自由选区，触摸拖出画布后从外侧抓回，黑色笔迹可落下。发现待查异常：副色设为红色时，移动后原位按整个外接矩形回填，轮廓外的白色像素（屏幕坐标 800,1350）也变红，落下后仍存在。尚未判定引入版本。

### 2027-01-01 · S0 修复选区手柄快速拖动失效

- SelectionDrag 按原始按下点命中缩放及旋转手柄，并立即应用 Pan 首帧位移；从框内经过手柄不会误触缩放。未扩大热区。
- 新增 3 项 Hypium 回归测试，总计 37/37 通过；ArkTS 检查 0 错误、3 个原有警告，调试构建和启动冒烟通过。模拟器右下柄向右下拖 300×180 物理像素：修复前 120ms 快拖未缩放，修复后 120ms、160ms、2600ms 均保持左上角不动且选框增量为 300×180；160ms 快速旋转后内容方向改变。

### 2027-01-01 · S0 画布回归基线（164a471）

- 在 DevEco SDK 环境运行 `hvigorw --mode module -p module=entry@default -p product=default test --no-daemon`。Hypium 34/34 通过（含原示例）：新增 30 项覆盖八方向共 240 组命中、尺寸与锚点组合，另 3 项覆盖半径边界/未命中、等距优先级和连续异轴移动。ArkTS 检查 0 错误、3 个原有警告；调试构建及启动冒烟通过。
- 平板模拟器 2880×1920：画笔、铅笔、橡皮、填充复测、撤销重做、矩形选区移动与慢拖缩放旋转、形状落下、文字输入提交、八方向画布缩放后单次撤销、标尺及缩放已观察。临时画稿未保存，已恢复当前包和 866×506、100% 空白画布。
- 对照 7968be0 与 164a471：等待工具切换后同点填充均成功；F11 后注入 Esc 均返回桌面，进程仍存活。快速拖选区柄未得到预期变换，慢拖可用，尚未归因。自由选区、越界抓回、取消、右键、图层限制、滚动、网格像素、适应窗口切回、主题切换等尚未完整验收。

### 2027-01-01 · 画布职责拆分

- PaintCanvasArea 只组装视口、标尺、滚动条与浮层。CanvasSurface 承载双画布和编辑覆盖层，CanvasDisplay 负责历史订阅与重投。
- CanvasGestures 按优先级选择拖拽处理器，统一转发更新与结束；WorkspaceInput 处理画布外触摸。选区和画布共用 HandleGeometry 的八方向命中与锚点计算。

2027-01-01 纵向标尺数字改为旋转 -90° 竖排（自下而上阅读、字顶朝条外缘、组顶对齐主刻度线下方 2px），对齐原版竖标尺的竖排数字样式。

2027-01-01 修复纵向标尺重影：横/纵共用渲染函数中清屏与背景未按方向交换宽高，纵向只在顶部 20vp 条带清屏铺底，滚动/缩放多次重绘后旧刻度与旧标签逐层叠加（数字成对重影、被旧主刻度线横穿、条带下方露出底色）。顺带在标尺 Canvas onAreaChange 强制重绘，规避组件尺寸变化时旧缓冲拉伸残留。

2027-01-01 查看菜单「标尺 / 网格线」功能可用（Ctrl+R / Ctrl+G）。标尺按原版 dump 几何实现：画布区顶部/左侧 20vp 刻度条 + 20×20 角块，#F3F3F3 底、#5F5F5F 内缘线与刻度，小刻度每 10 文档像素（屏距过密自动放大步长）、主刻度每 100 文档像素带数值标注（含负值），刻度相位对齐画布原点并随滚动/缩放同步；标尺占用视口空间，滚动条判定/居中/适应窗口随之收缩。网格线为每 10 文档像素的浅灰屏幕装饰（画在投屏层，不进文档位图/导出），过密（屏距 <3px）自动隐藏。2026-12-31 修正最近更新页颜色层级：标题与侧栏共用浅灰底，右侧使用更亮的圆角卡片，「试试看」固定在右下角。弹窗外保持透明。

2026-12-31 依据 UI_Dump/软件介绍.txt 细化最近更新页：使用 Fluent 背景色、右侧内容圆角，并为生成式清除与层增加「试试看」按钮，分别跳转到清除模式和图层面板。

2026-12-31 移除「最近更新」介绍页的变暗遮罩，保留介绍卡片阴影。

2026-12-31 新增命令栏「最近更新」介绍界面，展示创意合作伙伴、生成式清除和图层三项功能说明，支持左侧切换和右上角关闭。

2026-12-31 形状「大小」菜单的线宽单位由 px 改为「像素」，数字与单位之间保留空格。

2026-12-31 按原版重做形状描边、填充菜单，使用原版样图和选中标记。两者均可独立选择无、实色、蜡笔、记号笔、油画笔、普通铅笔、水彩画笔；「大小」控制描边宽度。编辑中的形状实时更新，纹理随笔画重放。

2026-12-31 关闭画布容器自身的滚动手势，避免拖动画布外侧控制柄时误移视角。保留横向和纵向滚动条。

2026-12-31 Copilot 下拉菜单接入「生成式清除」和「删除背景」，复用橡皮与图像组的现有操作。重复进入生成式清除时保留未应用的涂抹区域。

2026-12-31 启用「查看」菜单中的「始终显示工具栏」和「自动隐藏工具栏」，与工具栏原有入口同步勾选状态并共用保存设置。

2026-12-30 清除区域预览改为先用不透明笔触添加、减去区域，再以 42% 不透明度整体显示。重复涂抹不再加深，减去区域不再残留半透明蓝色。预览与应用共用蒙版绘制逻辑。

2026-12-30 优化橡皮「生成式清除」交互：清除按钮常驻嵌在大小滑条卡片内，切换模式时不改变两张滑条卡高度；开启后隐藏橡皮透明度滑条，点击「应用」且有画区时才可用。应用成功后保留清除模式以便连续操作，按钮再次点击或切换到其他工具时退出并清除临时区域。

2026-12-29 左侧浮动滑条按原版 `PaintUI.BrushSizeSlider` / `PercentageSlider` 几何修正外观：轨道改为 2.4vp 细轨，滑块去掉白色底盘与描边、只保留 12vp 强调色圆点（悬浮/按压 14/10），卡片内边距按 `UI_Dump\画笔.txt` 收紧为 8vp；「生成式清除」按钮从卡片外移回大小卡片内部，按原版 `magicEraserButton` 使用 28×28 且无底色，选中时描边高亮；两张滑条卡间距对齐 SlidersContainer 的 8vp。

2026-12-29 橡皮工具新增「生成式清除」区域编辑入口，布局按 `UI_Dump\生成式清除.txt` 的加/减模式、说明文字与「应用」工具栏还原。按要求不调用 HMS，先以半透明蓝色蒙版预览涂抹与擦除区域，点「应用」后只把蒙版包围盒替换为邻域盒式模糊并对边缘做 5px 羽化，结果作为可撤销命令进入图层历史，计算改为异步并显示忙碌遮罩。该实现是模糊修补替代，不会生成真实背景内容。模拟器实测：遮罩只覆盖涂抹区域，应用后仅中心被柔化，取消无副作用，撤销后恢复清晰笔迹。

2026-12-28 图像组「删除背景」接入 HMS Core Vision Kit 主体分割。无选区时处理当前图层整图；有选区时只替换选区内像素，支持普通/自由形状/反向选区，撤销重做沿用像素历史。`BackgroundRemovalHms.ets` 独立承载 `@kit.CoreVisionKit`；OpenHarmony 分支改用 `BackgroundRemovalOhos.ets` 空实现，不依赖 HMS Kit。

2026-12-28 工具栏显示模式改为切换时保存、启动时恢复。自动隐藏模式下不记忆浮层的临时展开状态，首次启动默认常驻。

2026-12-28 工具栏右下角新增「始终显示工具栏 / 自动隐藏工具栏」。自动隐藏时从命令栏临时展开，浮层不挤动画布；点击外部、窗口失焦或按 Esc 收起。

2026-12-27 缩放输入框改为编辑结束才应用：`PaintComboBox` 新增 `onCommitText`（回车 `onSubmit` / 失焦 `onBlur` 触发），内部用 `draft` 与外部 `value` 解耦；状态栏缩放框的 `onTextChange` 只记录不再 `setZoom`，避免逐字符重投整幅画布导致卡顿与输入干扰。回车/失焦按 `lastZoomText` 去重，非法输入忽略并回落真实值。棋盘格改为固定 16vp 不随缩放变化（原版语义）。滚动条箭头改用 Stack 居中、滑块与箭头同轴。

2026-12-27 打开带透明通道的图片（PNG 抠图等）时自动隐藏背景色，让棋盘格透出来：`DecodedImage` 增加 `hasAlpha`，解码后扫描 alpha 通道（大图按总像素自适应抽样，上限约 200 万采样点；读不到像素时保守按不透明处理），`applyDocument` 据此设 `layers.backgroundVisible`。不透明图片（JPEG/无 alpha 的 PNG）行为不变。模拟器验证：打开带透明区的 PNG 后背景自动隐藏、红色椭圆外直接显示棋盘格。

2026-12-27 修复形状工具的顺序问题：形状处于编辑状态（未应用）时点「新建」，新建后形状会被画到新文档上，而不是干净的空白图。根因是形状编辑会话挂在 `ToolSession.preview`，只在切换工具/点击外部时落盘；`newImageDocument` 只丢弃了浮动选区，会话存活到新文档，下一次点击才提交。现抽出 `endPendingToolWork()`，在**新建**与**打开图片**两处换文档前先 `onDeactivate()` 收口（多边形草稿一并收口）并清空残留预览。

2026-12-27 透明选择接通并在背景透明时自动留孔：① `paint.transparentSelection` 此前只有菜单勾选、无任何消费方，现于 `SelectionFloat.begin()` 生效——开启后抠掉选区内与颜色 2 一致的像素；② 修复移动选区后原位被擦成白洞：普通模式改为用颜色 2（背景色）回填原位，对齐原版；③ 图层背景设为透明（背景层隐藏）时，普通模式同样留透明区而不是填背景色，便于编辑带透明区域的图片。回填色随 `MoveSelectionCommand` 保存，撤销重做一致。模拟器验证：隐藏背景层后画线→框选→拖动→点框外落地，原位始终为棋盘格、无白块。

2026-12-27 修复主题从浅色/深色切回跟随系统时颜色混乱：`setColorMode` 只切换应用内资源解析，不会同步窗口系统栏，导致强制深色后顶部残留浅色状态栏（验收实测浅 `#CDDAE6` 压在深色内容上）。新增 `engine/theme/WindowTheme.ets` 统一按 `themeMode.dark` 刷新窗口底色与状态栏配色，设置页与 Ability 共用；启动、系统主题变化、应用内切换三处均走该函数。实测：强制浅色 `#F3F3F3`/深色 `#202020`/跟随系统随系统切换，状态栏与内容底色逐像素一致。

2026-12-27 新增设置页：点击命令栏齿轮打开，宽窗口双栏、窄窗口单栏。应用主题卡片可折叠，支持浅色、深色和使用系统设置，选择即时生效并记住上次偏好。关于画图显示安装包版本，提供许可条款、项目主页、使用文档与反馈入口。支持返回箭头、系统返回和 Esc；设置页打开时不处理绘图快捷键。平板模拟器验证三种主题、重启恢复深色、卡片折叠及返回画布。

2026-12-26 发布 v26.12.26.001，发布附件为 **HAP + APP 两个未签名包**（与其它项目一致）：签名包只能在签名机器的已注册调试设备上安装，其他设备下载后无法安装，因此统一上传未签名包，由使用者自行用本地证书签名。本版内容：

2026-12-26 修复透明画布上移动选区后留白、内容消失或多出缩小副本的问题。预览、确认和历史重放共用文档像素坐标，在当前图层清除选中部分后只贴一次浮块，不再重复缩放底图。模拟器验证：完整矩形及局部右下角拖动后点击框外确认，原位透明、目标尺寸正确；局部移动撤销后恢复，重做轮廓与确认时一致。

2026-12-26 图层背景色改用「编辑颜色」对话框：点背景色块打开与颜色1/颜色2 同一个 HSV/RGB 对话框（初值为当前背景色），确定只写图层背景色，不改画笔颜色、也不触发文本/形状样式同步；删除临时的替代调色板对话框。同时整理深色主题资源：补齐 `dark/element/color.json` 全部 79 个颜色 token（取自 `UI_Dump\*深色.txt` 的 Fluent 深色 brush 值），强调色改 `#4CC2FF`、主文本纯白、窗口底色 `#202020`；画布/面板棋盘格改用原版 `Checker.png`（16×16，`base` 与 `dark` 各存一份原版贴图）平铺——画布按 1 图素 = 1 文档像素 × zoom，缩略图与背景块同一张贴图、深色自动取深色版；色板描边改为跟随主题。窗口底色与 `onConfigurationUpdate` 联动。模拟器验证：深色下背景色改为红色且颜色1仍为黑色，隐藏背景后画布与面板显示深灰棋盘格，查看菜单/功能区/状态栏均为深色。并从原版 `Assets\theme-dark` 按「图名归一化 + 代码实际引用名」建立映射，导入 63 个有独立深色配色的图标（铅笔/画笔/橡皮/填充/取色器/放大镜/文字等笔刷类，笔身保持原色、深色部件换白；层/形状/工具/颜色/Copilot/保存/翻转/重设大小/移除背景等），打印按同样的 FontIcon 字形重新提取为白色；再对原版没有资源的单色图标（选择、裁剪、撤销重做、剪贴板、新建打开、设置反馈、书法/缩放等）按深色规则反白补充 50 个，`dark/media` 合计 113 个。
2026-12-25 新增图层功能：功能区「层」按钮右侧停靠 107vp 图层面板（圆形新建层按钮、82×82 棋盘底缩略图、底部背景色块），每个图层是独立位图，可分别绘制、隐藏、改序、复制、向下合并、删除，全部进入撤销栈；背景色/显隐独立于图层，背景块右上角眼睛与图层同款（点眼睛只切显隐、点色块改色），隐藏背景后画布显示透明棋盘格；编辑中（自由笔画/形状调整框/橡皮预览）由预览层自己补画棋盘格，不会在落笔过程中变成"真透明"、松手后又恢复。橡皮改为擦除本层像素（露出下层），删除选区清成透明，取色读可见合成结果，导出按可见层合成（隐藏背景时 PNG 带透明）。模拟器逐像素自检 15 项全过（遮挡、隐藏、擦除露底、移动、合并+撤销、复制/删除、整图翻转、白底/透明 PNG），界面验证两层分别落笔、眼睛开关、隐藏层拒绝绘制、撤销单笔回退。

2026-12-25 形状编辑框实时跟随颜色和边框样式：编辑中的形状会立即响应颜色1/颜色2、轮廓宽度、填充模式和填充大小，不再只影响下一次新绘制的形状；颜色按创建时左/右键使用的颜色槽更新，编辑颜色对话框确定时也会同步。模拟器验证：三角形编辑框内切换红色立即变红，轮廓改为 8px 立即变粗。

2026-12-25 形状绘制改为“先预览调整、最后落图”：拖出形状后保留矢量预览并显示与选区一致的可调框（8 个控制柄 + 旋转按钮），可移动、缩放、旋转；点击画布其他位置或切换工具时才一次性写入文档位图。这样调整过程中不会提前栅格化，避免放大后变成马赛克。模拟器验证：三角形绘制后可拉大、点击外部提交；切换工具也会自动提交，撤销可清除。

2026-12-24 启用多边形形状工具：先拖出第一条边，再依次点击各顶点；绘制过程中保持开放折线，只有双击确认或切换到其他工具时才自动闭合提交。多边形按实际顶点路径渲染，支持现有轮廓/填充/大小设置。原来的五边形只是静态替代，现在选择“多边形”不再固定画五边形。模拟器验证：拖出首边并点击两个顶点时显示开放折线，切换工具后自动闭合为四边形，撤销可清除。

2026-12-24 启用放大镜工具：鼠标左键单击放大 25%，右键单击缩小 25%；触摸屏没有右键，只保留放大（25%）。缩放复用现有 `zoomBy`，结果吸附到 5% 并限制在 10%–1000%。模拟器验证：触摸连续点击 100%→125%→150%，鼠标左键 150%→175%。

2026-12-24 文字框不再被钳制在画布内：拖拽创建文字区、调整宽高时可跨出画布边界；默认单击创建的文本框也不再因靠近边缘而被压缩宽度。模拟器验证：从画布内拖到画布左侧外创建 200×100 文字区，边框和控制柄完整越出画布显示。

2026-12-24 文字工具支持两种创建方式：在画布上拖拽可像选区一样先框出文字区，松开后进入文字编辑；直接单击仍保持原来的默认 240px 文字框创建方式。拖拽过程中只显示选区样式虚线边框，不显示控制柄；Esc 可取消正在创建的文字区，新建后自动聚焦输入框可直接输入。模拟器验证：拖拽 250×90 区域生成对应文字框并直接输入，单击仍生成默认宽文字框。

2026-12-24 修复文字框控制柄错位：覆盖层之前用带参 @Builder 连续绘制 8 个句柄，调整文字框尺寸后会残留旧位置/叠在框内；改为显式 8 个节点，宽高变化和旋转后句柄都贴合边框。模拟器验证：拉宽、加高及旋转后八个控制柄位置正确。

2026-12-24 文字工具加入旋转支持：编辑框复用选区的旋转按钮，拖动后文字框、八个控制柄和预览文字一起绕框中心旋转；`StrokeItem` 记录旋转角与框高，提交渲染器用同一中心旋转，预览与落图一致。模拟器验证：30° 和 75° 旋转时边框/文字/光标同步，提交后旋转文字正常落图，撤销可清除。

2026-12-24 修复文字编辑框行距和字形高度错位：TextArea 光标行高、画布文字字体之前都缺少屏幕密度补偿，在 density 2 平板上分别只有文字行距/字形高度的一半，导致第二行光标落在两行中间像多一个空行，且字符只有占用空间一半大。现在输入层行高按 `字体大小 × 缩放 × 1.25 × 屏幕密度` 换算，画布文字字体和换行测量按 `字体大小 × 屏幕密度` 换算，编辑态光标、预览和提交结果共用同一套像素尺寸。模拟器验证：ABC/回车/DEF 两行紧凑、字符占满行高、光标落在 DEF 行，提交后行距和字形不变，撤销可清除。

2026-12-24 文字工具编辑框复用选区的黑白相间虚线边框与 8 个白底黑边控制柄，不显示位图旋转按钮。拖动角或边中点可调整尺寸，自动折行只作用于渲染副本，拉宽后恢复排版；编辑期间隐藏画布缩放柄。平板模拟器验证：八柄可见，右下柄同时调整宽高，右侧柄缩窄后换行、加宽后恢复，输入、切工具提交与撤销正常。

2026-12-23 图像组的旋转和翻转改为选区优先：存在选区时只抬起并变换选区内的像素，画布尺寸保持不变，选区按实际变换结果更新并保留控制柄；无选区时仍按整幅画布变换。新增 `SelectionPixelTransform`（矩形/自由格式/反选补集共用，掩码随内容一起旋转/翻转）与可撤销的 `SelectionTransformCommand`。MatePad Pro 模拟器验证：在空白画布建立 99×50 选区执行向右旋转后，画布仍为 402×449，选区变为 50×99；在选区内画横线后旋转 90°，线条变为竖线且选框随内容旋转。

2026-12-23 将「反向选择」改为即时动作：菜单不再显示为选中开关，点击后把当前选区转换为画布内的实际补集范围并按操作记录历史。补集可像普通选区一样移动、删除、复制，控制柄与旋转按钮同普通选区一致；补集包围盒内任意位置（含孔洞）拖动都按移动处理，不会误变成新建选区；补集边界显示实际外轮廓与内部孔洞轮廓。MatePad Pro 模拟器验证：红底矩形选区反选后显示画布外围与矩形孔洞边界及外侧控制柄，拖动右下控制柄可缩放补集，从孔洞中心拖动可直接移动补集，删除仅清除补集，撤销恢复红底，重做恢复补集结果；撤销反选恢复普通矩形选区，重做恢复补集。

2026-12-23 矩形和自由格式选区可拖出画布四边。浮动时保留整个选区及原始像素，超出画布的部分暂不显示，可从画布外的选框抓回；放下时才裁去越界内容，不扩大画布。复制、裁剪与历史选框按落地后的画布交集处理。MatePad Pro 模拟器验证：矩形部分越过左边、整块移出后从外侧抓回，红色笔迹恢复为原有 3780 个屏幕像素；从右边部分移出后落地只保留可见部分。自由套索上移越界后从上方拖回，再从下方越界放下。两组撤销、重做截图均与对应状态逐像素一致。

2026-12-23 修复自由格式选区浮动时原位整块矩形变白的问题。抬起选区时按同一份像素掩码生成浮块和原位白色遮罩，套索外的像素保持可见；重复拖动复用遮罩，放下或取消时释放。MatePad Pro 模拟器实测：红底三角形套索连续移动两次，两次浮动预览的原位与落地后逐像素一致；撤销、重做及后续矩形选区移动正常。

2026-12-22 选择 → 自由格式：拖动时沿已走过的轨迹实时显示黑白相间虚线，松手才闭合并显示包围框和手柄。预览只在屏幕层追加新线段，不修改原图，整个选区只记一次历史。MatePad Pro 模拟器触屏直线拖动实测：中途两次截图中轨迹持续延长且无矩形框，松手后选框出现；撤销一次无残留，重做恢复。连续手绘转弯未做实机验证。

2026-12-22 修复选区与图片历史不同步：框选、套索、重新选择、全选、反选和取消选择按操作记录快照，不把拖动中间帧记入历史，也不把纯选区操作标为图片修改。工具栏和快捷键统一处理浮动选区，移动、粘贴、裁剪和画布变换撤销时同步恢复选区，位图重放不再覆盖选框。

2026-12-22 修复油漆桶在高密度屏幕上只填到画布左上角的问题：离屏位图的文档坐标变换会同时缩小 `putImageData` 的写回区域。像素读取仍按位图原生 vp 取整幅，填充结果在单位变换下按原尺寸写回，再恢复文档坐标变换，避免影响后续绘制及历史重放。MatePad Pro 模拟器实测：402×449 空白画布从右下角点填后四角和中心均着色，撤销恢复空白、重做恢复填色；绘制封闭矩形后填充内部，外侧保留原色。

2026-12-21 新增原版「旋转自定义」功能（图像 → 旋转▾ → 旋转自定义）：① **旋转菜单对齐原版** `UI_Dump\旋转菜单.png`——四行都带图标（PaintIcons.ttf 新提字形：E662 向右旋转 / E663 向左旋转 / E664 旋转 180 / E7AD 旋转自定义 → `paint_menu_rotate_right/left/180/custom.svg`），并新增第 4 行「旋转自定义」；② 新对话框 `view/RotateCustomDialog.ets`（对齐 `UI_Dump\旋转自定义对话框.txt/.png`）：卡片 320、标题「旋转自定义」20 号、内容 = 270×33 数字框（未编辑显示 `N°`、聚焦编辑裸数字、右侧 ✕ 清空）、空值红框且「确定」置灰、非法内容失焦静默回退、底栏 确定（主）/取消 等宽；③ `PaintTextBox` 新增可选清空按钮（`clearable`/`onClear`，40×33 热区、12×12 ✕ #9E000000，默认关闭不影响既有对话框）；④ 引擎：新 `engine/image/PixelRotate.ets`（任意角旋转最近邻反向映射，**顺时针为正**，画布按外接矩形扩张，空白透明同倾斜）+ `ImageTransforms.rotateCustom`（90 的整数倍走既有精确像素路径、0° 无操作、入 DocumentTransformCommand 可撤销）；⑤ `PaintModel` 新增 `rotateCustomOpen`，`Index` 挂载对话框，`KeyboardShortcuts` Esc 链加入（位于 resizeOpen 之后）。**实测**（MatePad Pro 平板模拟器 2880×1920，L0 全展开 + 临时强制 L2 折叠态各一轮）：菜单四行图标正常（展开态与折叠浮层内二级弹层都验）；对话框几何与 dump 一致（标题 1120..1760px=320vp、输入框 270×33、✕ 40×33、按钮 131×32 间距 8）；聚焦显示裸数字、✕ 清空后空值红框且确定置灰、输入 abc 红框且确定置灰（失焦回退 0°）、输入 45 **直接点确定**（不先失焦）也能生效——首版只在失焦提交导致点确定仍按 0° 旋转，已改为输入即回传有效值；45° 画布 376×246→440×440；画 L 形后 30° 顺时针旋转 449×402 且笔迹方向正确；-90 走精确路径 376×246→246×376；60°→402×449；撤销恢复原尺寸与内容；折叠态链路：图像浮层 → 旋转▾ 二级弹层（4 行带图标）→ 旋转自定义 → 对话框弹出且两层弹层收起；取消按钮关闭对话框。已知：输入框聚焦时 Esc 先收键盘/失焦（系统行为），失焦后再按 Esc 因焦点未回到根 Stack 会被系统当返回键（既有带输入框对话框同样现象，未改）。截图 shots/rc01、rc02、rc09、rc10、rc12、rc20。

2026-12-21 折叠态「图像 / 工具 / 形状」浮层改为**原版折叠组形态**（取代 12-20 的临时文字菜单方案，用户要求："相当于把展开状态的工具组整体收进了浮层里"）：三个组各自把展开态内容抽成 `*GroupBody`（`@ComponentV2`，`@Param inFlyout` + `@Param onClose`），展开态与折叠浮层**共用同一套图标网格 / 按钮**，只差「组名」与「动作后是否收起」——图像组 2 行 × 3 列（裁剪 / 旋转▾、背景消除 / 翻转▾，重设大小定位第三列）、工具组 2 行 × 3 列（铅笔/填充/文本、橡皮擦/取色器/放大镜）、形状组 7 列形状网格（可竖滚）+ 轮廓▾ + 填充▾ + 大小按钮。浮层卡片改用 `popupColor = fluent_solid_bg_tertiary` + `radius = paint_radius_card(8)` + 8vp 内边距、无箭头，**不再显示组名**（对齐原版 WinUI 折叠组浮层）；选定工具 / 选定形状 / 裁剪 / 旋转 / 翻转 / 重设大小后浮层自动收起，二级弹层（旋转、翻转、轮廓、填充、大小）在浮层内正常打开（实测 bindPopup 支持弹层内再开弹层，关父浮层时一并消失）。删除临时菜单组件：`ToolFlyoutRow`、`ShapesCollapsedFlyout`、图像组 MenuRow 列表（`ShapesFlyout.ets` 只留三条下拉行组件）。形状网格显式 `.width(190)`（7×26+6 间距+2 描边），否则进浮层后会被父约束拉宽成整屏。**验证**（Mate 90 Pro 手机模拟器，366vp = L4 六组全折叠）：选浮层 — 图像浮层图标网格与展开态逐元素同位置（裁剪 190..302 / 旋转 330..519 / 背景消除 190..302 / 翻转 330..519 / 重设大小 477..589 居中），旋转▾ 二级弹层 → 选「向右旋转 90°」画布 1152×648→648×1152 且两层弹层收起；工具浮层 2×3 图标 → 选铅笔后浮层收起、工具折叠项出现整组选中框；形状浮层 7 列网格 + 轮廓/填充/大小，选矩形后浮层收起并激活形状工具、重开后矩形带蓝框，轮廓▾ 二级弹层选 5px 后两层收起；重设大小 → 弹出「重设大小和倾斜」对话框且浮层已收起（取消后回到主界面）。**展开态回归**：临时把折叠阈值首档改成 `w>=300` 强制 L0 抓图对比——Ribbon 带（y180..560）逐像素对比 max diff 10、无 >30 差异，暗像素列分段两侧完全一致（选择/图像/工具/画笔组与组名位置零偏移）；形状组滚动查看 7 列 3 行 + 滚动条正常。截图 shots/fly04、fly07、fly09、fly11、fly15、fly16。

2026-12-20 折叠功能区补齐图像、工具、形状三组浮层：图像菜单接入裁剪、左右旋转、180°旋转、水平/垂直翻转及重设大小，背景消除保持置灰；工具菜单可选择铅笔、填充、文本、橡皮擦、颜色选取器、放大镜，并标出当前工具；形状浮层提供全部 23 种形状，以及轮廓、填充、大小选项，长内容可滚动。各入口沿用系统 bindPopup，选择工具/形状设置后自动收起；选择形状设置时同步激活形状工具。Mate 90 Pro 手机模拟器实测：三类浮层正常弹出，形状菜单中部上滑可访问填充/大小项，点击设置后菜单关闭且形状组出现选中框；工具菜单选择铅笔后菜单关闭且工具组出现选中框。背景消除仍置灰（原功能未实现）。

2026-12-20 GitHub 镜像仓库（WIN2OH/Painter2OH）的 Wiki 首次发布并修好显示问题：用 `scripts/publish_wiki.py publish --platform github` 把 `docs/` 五个页面推到 GitHub Wiki（此前仓库里只有一个 33 字节的初始 Home，等于空白）；修 `build_sidebar()` 把首页源文件 `README.md` 生成死链「README」（GitHub 没有这个页面），首页改为固定排第一并指向 `Home`；`docs/` 补 GitHub 信息——许可更正为 MIT + NO CLAUDE、增加镜像仓库链接、克隆命令给 Gitee/GitHub 两套。注意本机访问 GitHub 需走代理 127.0.0.1:7897，脚本自身不设代理，靠 `http_proxy`/`https_proxy` 环境变量。

2026-12-20 许可证由 MIT 改为 **MIT + NO CLAUDE（MITNC-1.0，SPDX `LicenseRef-MITNC-1.0`）**：LICENSE 换为该协议原文（版权方改为 BUGP Association），除 Anthropic PBC 及其关联方/代理系统外仍等同 MIT 宽松授权，并保留禁止抓取/训练/蒸馏/评测的排除条款与传递义务；README 徽章与「许可证」小节同步说明。

2026-12-19 修复重设大小对话框两处回归：RadioDot 的 checked 由普通字段改为 @Prop（此前单选切换不刷新，百分比/像素单位切换无反应）；ResizeDialog 勾选保持纵横比时百分比分支误乘画布宽高比（100% 被改成 180%），改为百分比直接同步两值。同时倾斜写回链路收敛：ImageTransforms.blank 改为显式传入完整 RGBA 数组并用 LengthMetricsUnit.PX 构造 ImageData，避免行宽取整导致错行；PixelShear 在分配中间缓冲前预检倾斜后的最终尺寸（防大角度撑爆内存）；DocumentTransformCommand.replayPixels 改为 putImageData 前 setTransform(1,0,0,1,0,0) 并在 finally 恢复，重放只写像素不改文档尺寸。平板实测：百分比↔像素切换显示 1152×648/100% 正确；30° 水平倾斜后内容完整、笔画粗细不变、画布 1387→1761 按需扩张、方向为「上边右移」；点击撤销按钮后画布回到 1387×648 且 L 形复原。

2026-12-19 DeepSeek 修复倾斜像素链路：新增 `engine/image/PixelShear.ets`，用最近邻缩放 + 逐行/逐列整数平移实现水平/垂直倾斜，画布按位移范围自动扩张，连续倾斜不重采样、不缩小、不裁切；`ImageTransforms.resizeSkew` 接入该算法。最终发现并修复关键单位问题：HarmonyOS `createImageData(width,height)` 默认参数按 vp 解释，density=2 时会产生两倍宽高的缓冲，导致旋转/倾斜内容重复缩小；现用 `new ImageData(w,h,undefined,LengthMetricsUnit.PX)` 显式建立文档像素缓冲。平板实测：L 形倾斜方向正确、笔画粗细/长度保持；连续第二次倾斜不再缩小；画布尺寸按需要变化。

2026-12-18 (2) 修三处（用户反馈）：① 创建选框时画面不停闪烁——setSelectionRect/setFreeSelection/moveSelectionTo 每帧都在自增 @Trace selMaskVersion，导致整块画布重建；现仅「反向选择」这类几何不变的语义变化才自增版本号，框选过程只更新几何字段。② 旋转结果完全错误（内容重复、画布被一起转）——根因是像素缓冲单位不一致：实测 getImageData(0,0,648/2,1152/2) 返回 648x1152（文档像素），而 createImageData(1152,648) 返回 2304x1296（参数按 vp、返回按物理像素）；两者宽度差 2 倍导致写回错行、内容重复。修法：新建缓冲统一传 w/d, h/d（见 ImageTransforms.blank）。③ 倾斜重新启用（同一根因已修）：纯倾斜时画布保持原尺寸、内容按中心斜切。实测：向右旋转 90 度后画布 1152x648 变 648x1152、内容无重复；水平倾斜 20 度后画布仍 1152x648、L 形笔画正确倾斜。

2026-12-18 Phase 6 剪贴板（剪切/复制/粘贴）+ 倾斜临时下线。① 新增 engine/selection/SelectionClipboard.ets：复制=把选区像素（无选区时整幅）捕获为 PixelMap 存应用内剪贴板；剪切=复制+删除选区内容（可撤销）；粘贴=贴到文档左上角（超出画布等比缩小）并自动框选，作为 ImageCommand 入历史可撤销。模型新增 @Trace clipboardHas 驱动「粘贴」可用态；编辑菜单三项接真逻辑，快捷键 Ctrl+X / Ctrl+C / Ctrl+V 接入。实测：复制后「粘贴」由灰变可用；粘贴内容落在画布左上角并被 298×104 选框框住。② 反向选择补验：画布边缘出现相间虚线，删除后框内保留、框外整幅清空。③ 倾斜（斜切）临时下线：像素映射在「缓冲像素 vs 文档像素」比例上踩坑（内容重复、画布被撑大到数倍），对话框里倾斜输入置灰并标注「暂不可用」，应用时按 0 处理，仅保留尺寸缩放；斜切待重写后再放出。

2026-12-17 (6) 修复移动选区后手柄一直隐藏（用户反馈）：覆盖层隐藏句柄依赖 SelectionFloat.transforming，但它是普通 static 字段（不可观察），而且浮动选区常驻后没人复位，导致句柄永久隐藏。改为模型里新增 @Trace selMoving：拖动/缩放/旋转期间置 true（隐藏句柄），松手立即置 false（恢复句柄与旋转钮）；覆盖层 drafting 现在读 paint.selDrafting || paint.selMoving || SelectionFloat.transforming。实测：拖动内容放下后 8 个句柄与旋转钮立即恢复显示。

2026-12-17 (5) 修两处浮动选区遗留问题（用户反馈）：① 撤销后选框不动——MoveSelectionCommand.revert() 之前只置 needsReplay，没把选框设回原位；现改为 revert 时切回选择工具、按原选框 setSelectionRect，并保留 replayPixels() 只还原像素不改选框。实测：拖动放下后撤销，像素与选框都回到原位。② 新建图片把浮动内容带进新图——浮动选区属于旧文档，新建/打开/导入时未清理；现于 newImageDocument() 与 loadAndApply() 开头调用 SelectionFloat.cancel()。实测：浮动状态下 文件→新建→不保存，新图完全空白。

2026-12-17 (4) 选区改为**浮动模型**（用户反馈：连续拖动会在每个经过的位置都留白洞；撤销只恢复像素不恢复选框）。① 松手不再提交：选区内容继续浮动，只有「放下」（点击框外 / Esc / 切换工具 / 撤销重做前）才落地 —— 反复拖动只保留最初抬起处的一个空白；② 浮动内容改为画在**屏幕预览层**（普通 Canvas 上下文，drawImage 可靠；离屏文档分辨率位图的 drawImage 实测不落地），目标位置直接取当前选框，杜绝"幽灵偏移"；③ `MoveSelectionCommand` 记录原选框与目标选框：`apply` 把选框移到目标、`revert` 设回原位，并新增 `replayPixels()` 只还原像素不改选框（否则撤销后会被重放覆盖回目标位置）。实测：连续拖动仅一处白洞；单次拖动 +300,+300 落点精确（选区 1300–1500 → 空洞 1300–1499，内容落 1595–1779）；撤销后像素完整恢复。

2026-12-17 (3) 修复拖动选区内容空白/错位（平板模拟器实测通过）：根因是"擦除源区"改用了 getImageData/putImageData，紧随其后的 drawImage 便不再落地（目标区空白、内容消失）。改为混合实现——**矩形选区仍走历史验证可靠的 `fillRect` 擦白 + `drawImage` 贴图**，只有自由格式/反向选择才用整幅像素搬运；同时保留"目标位置统一夹取、提交以当前选框为准"。裁剪/翻转/旋转/重设大小走纯像素链路（`getImageData` 整幅 → 数组映射（最近邻反向映射）→ `putImageData`），实测裁剪后画布尺寸=选区尺寸、内容位置正确。

2026-12-17 (2) 选区移动/裁剪渲染链路重写为纯像素运算（用户反馈：拖动选区内容尺寸不对、内容落在选框外或消失）。排查结论：drawImage(PixelMap) 画进文档位图（OffscreenCanvas）时内容不落地（目标区为空、原位已擦），而 getImageData/putImageData 通道（油漆桶 PixelOps.floodFill 长期在用）可靠。因此：① ImageTransforms 全部改为「整幅 getImageData → 数组搬运/映射（裁剪/翻转/旋转/重设大小与倾斜，最近邻反向映射）→ putImageData」，不再使用离屏 drawImage/translate/rotate；② MoveSelectionCommand 改为整幅读出 → 临时缓冲保存选区像素（按掩码）→ 原位擦白 → 按偏移写回 → putImageData，预览走同一函数；③ DocumentTransformCommand 存 ImageData 并用 putImageData 1:1 写回；④ 拖动选区时把目标位置统一夹取到画布内（SelectTool 只算一次坐标，paint.moveSelectionTo 与 SelectionFloat.moveTo 共用），提交时目标位置以当前选框为准，避免选框贴边后内容继续跟手造成错位。

2026-12-17 选区/图像变换一轮修复（用户反馈：自由选区轮廓偏移且丢失包围盒与句柄；裁剪与移动的位置/大小往左上偏）。① 套索轮廓改 Canvas 命令式绘制：ArkUI 的 `Path` 组件会把 commands 归一化缩放，导致轮廓缩短并向左上偏移 —— 现用覆盖层内 Canvas 按「文档坐标×zoom」直接描边（白色实线打底 + 黑色虚线叠加），并保留包围盒虚线、8 个句柄与旋转手柄（自由格式不再隐藏句柄）。② 手势抬手坐标丢失修复：`PanGesture.onActionEnd` 原本传 `ToolEvent(0,0)`，自由格式选区与形状提交拿不到真实终点（表现为轮廓只画一半）—— 改为缓存 `lastDocX/lastDocY` 并在抬手/取消时使用；自由格式拖动中不再每帧写 `paint.selPath`（每帧给 @Trace 数组赋值会重绘覆盖层并打断手势），只更新包围盒虚线，顶点在抬手一次性提交。③ 裁剪改「直接区域取图」：`DocumentBitmap.ctx.getPixelMap(x/d, y/d, w/d, h/d)`（与浮动选区捕获同一 API 与同一密度换算），不再用「离屏 translate 后 drawImage」——后者实测产出空白画布。④ 变换结果贴图改走 vp 原生 1:1（与 MainCanvas 投递同一路径）：`setTransform(1,0,0,1,0,0)` + `drawImage(pm,0,0,newW/d,newH/d)`，贴完恢复文档坐标变换。已通过：旋转 90°/水平翻转/撤销重做（内容按预期位移）、裁剪后画布尺寸=选区尺寸、全选裁剪内容不丢失。

2026-12-16 新建图片沿用当前画布的像素宽高，清空绘图内容、历史和保存目标。模拟器验证 100×100 画布直接新建和有笔画时选择“不保存”后新建，两种情况下均保持 100×100，测试笔画已清除。

2026-12-16 修复拖动画布控制柄后通过图像属性改尺寸立即回退的问题。图像属性和控制柄共用可撤销的尺寸命令。位图重绘和快照失败时的重绘只还原像素，跳过历史尺寸写入。模拟器验证从 495×116 改为 1152×648 后撤销、重做正常，手动输入 547×116 后冷启动保持该尺寸。

2026-12-16 橡皮改为对齐像素网格的方形笔尖，按采样点绘制，独立记忆粗细和不透明度。同一笔内重叠方块一次填充。模拟器黑底测试中，50% 和 100% 不透明度分别得到灰色和白色方块，边缘无额外过渡色。

2026-12-15 画笔与铅笔的大小/不透明度设置分开（用户要求：互不影响）：`PaintState` 新增 `pencilSize`(38)/`pencilOpacity`(100)/`brushOpacity`(100)（`brushSize` 保留为画笔+橡皮共用；`opacity` 保留给形状/文字），并提供 `sizeOfTool/setSizeOfTool/opacityOfTool/setOpacityOfTool(tool)` 统一取写入口；`FreehandTool` 增加 `tool` 字段（构造时传入所属工具，`AllTools` 注册三个实例各带工具），落笔宽度/透明度改走 `paint.sizeOfTool/opacityOfTool`；`PaintCanvasArea` 左侧两滑条 getValue/setValue 改走 `paint.tool` 对应的工具值。**验证**（模拟器 2300×1400，滑条滑块蓝像素质心 y 量化）：铅笔态把大小拉到上方(cy 1078→920)；切画笔 → 大小回到 38(cy 1077)、透明度仍 100；画笔态把透明度拉到下方(cy 907→1091)；切铅笔 → 大小仍 90(cy 920)、透明度 100(cy 907)；切回画笔 → 大小 38/透明度约 30 保留；两笔行为实测：铅笔(大/100%)线宽 55px 纯黑 minLum=0，画笔(中/约30%)线宽 23px 半透明 minLum=171（sep08..sep14）。

2026-12-15 折叠态也补上整组选中描边（用户要求）：CollapsedItem 新增 `@Param selected`——选中时整项 1px 强调色圆角描边 + SURFACE 淡底（与展开态 SplitButtonFrame 同一视觉），hover 仍叠淡灰底；SelectGroup 折叠分支传 `paint.tool === PaintTool.Select`、BrushGroup 折叠分支传 `paint.tool === PaintTool.Brush`（@Param 传值，规避坑 7）。**验证**（1200×1300 物理 = L3 档，工具+画笔均折叠）：启动默认画笔 → 画笔折叠项 418 蓝像素整框、选择项 0；点选择折叠项 → 菜单弹出（矩形/全选/透明选择）→ 选矩形 → 选择项 418 蓝、画笔项 0（col03/col04 特写/col05）。配色统一：外框 ACCENT（#0067C0）、底色 SURFACE（= paint_hover_bg #09000000，浅灰）。
2026-12-15 选择/画笔组拆分按钮**选中态整体描边**（用户反馈：原版整个描边，当前只有上面的按钮描边）：原 IconButton 只画图标半侧 38×38 选中蓝框，原版是 1px 强调色圆角框包住「图标 + 下方下拉箭头」整组（caption 在框外）。**实现**：① iew/Common.ets 的 IconButton 新增 `@Param bare`——拆分按钮内的图标不画自身选中底/描边（hover 保留），选中样式交给外层；② 同文件新增 `@ComponentV2 SplitButtonFrame`（背景层组件，`@Param selected/frameW=38/frameH=56`，Column 铺圆角底 + 1px ACCENT 描边；**无子内容**，叠在按钮组合下方用）；③ SelectGroup 新增 `@Builder selectSplitContent()`（IconButton bare:true + 38×18 chevron 条/菜单），展开分支改为 `Stack(){ SplitButtonFrame(selected: paint.tool===PaintTool.Select); Column(){ selectSplitContent() } }`；BrushGroup 同构（rushSplitContent() + paint.tool===PaintTool.Brush）。**坑**：第一版把 `paint.tool === ... ? SURFACE : ...` 直接写在外层普通 Column 的 `.backgroundColor/.border` 内 → 工具切换后描边不刷新（V2 在 build 修饰符里直读跨组件 @Trace 单例依赖收集不可靠，同坑 7）→ 必须经子组件 `@Param` 传（SplitButtonFrame）；另首次尝试 `@BuilderParam content` 包内容编译失败（`'@BuilderParam' property can only initialized by '@Builder' function`）→ 改背景层方案。**验证**（2in1 模拟器 L0 全展开 2300×1400）：启动默认画笔 → 画笔组整组蓝框（360 蓝像素）；点选择图标 → 选择组整组蓝框 360、画笔组 0；点回画笔 → 选择组 0、画笔组 360；点画笔箭头 → 9 笔刷菜单正常弹出（shot L0_00..L0_04）。**注意**：折叠档（L1+ 选择组、L3+ 画笔组）走 CollapsedItem 无此框，属原版折叠语义；此前在 1600 宽窗口测得「无框」实为 collapsed≥1 折叠态，勿误判。
2026-12-15 修复选区坐标偏移（用户反馈：选择工具坐标有问题，画面会偏移缩放也不对）：**根因**——`getPixelMap/getImageData/putImageData` 是 **vp 原生坐标**（忽略 `setTransform` 变换），而位图管线下渲染目标是文档位图（物理像素 = 文档像素×density，vp 尺寸 = w/density）——`SelectionFloat.begin()` 直传文档坐标 `(sx,sy,sw,sh)` 给 `getPixelMap`，实际捕获的区域偏移了 density 倍（模拟器 density=2 → 捕获区域在 2 倍远处），移动选区时搬运的像素与选框完全错位。**修复**：① `SelectionFloat.begin()`：`getPixelMap(sx/d, sy/d, sw/d, sh/d)`（d = `DocumentBitmap.density`）；② `PixelOps.floodFill/pickColor` 同类隐患一并修正（`getImageData(0,0,W/d,H/d)`——旧代码在屏幕画布上靠区域 clamp 退化正常，位图管线下 putImageData 会错位；seed 坐标按返回 ImageData 实际尺寸归一，自洽）。**验证**（模拟器 100%+200%）：铅笔画点位置精确（点击 (800,700) → 点 (799,699) 中心）✓；框选虚线框 = 拖拽区域（60×60 物理框=30×30 文档像素）✓；拖动选区后**原位完全清空**（dark=0）+ 新位点本体精确（+50,+50 文档偏移）✓；200% 缩放下框选/句柄位置同样正确 ✓。之前"800×400 画布上选框套不内容"的症状即此 bug。2026-12-15 构建警告清理（用户要求：优化 Function may throw exceptions 等警告，从 26+ 条降到 2 条）：① **「可抛 API」类**（getContext/px2fp/display.getDefaultsync/fs.open/write/packToData/terminateSelf/viewPicker.save/controller.show）——新增 `view/Common.ets` 的 `hostContextOf(component)` 统一入口（`getUIContext().getHostContext()`，替代已 deprecated 的全局 getContext；9 处视图调用替换：CommandMenus×6/PaintCommandBar×2/SaveChangesDialog×2/Index×1）；`px2fp` 全局函数已 deprecated → `PaintCanvasArea.safePx2fp`（改走 `UIContext.px2fp` 实例方法，失败回退原值）；密度读取（DocumentBitmap/Preview）包 try 兜底 1；`CanvasExporter` 导出函数改返回 `PixelMap | null`/`ArrayBuffer | null`（内部 try，调用方 ImageSaver/ImageSharer/ThumbnailPanel 判 null 或 throw Error 上抛统一 toast）；`ImageSaver.writeFile/pickSaveUri` 内部 try 转 Error 上抛；fire-and-forget 的 async 调用统一补 `.catch()`（PaintCommandBar/CommandMenus/KeyboardShortcuts/ImageDocument.requestOpenDocument/SaveChangesDialog.saveThenContinue 改 then/catch 链）；`ImageSharer` 写盘/面板 show 包 try。② **deprecated/用法**类：TextArea `.key()` 删除（'key' can only be used for testing 警告；key 原为强制刷新 hack，text 绑定本身会刷新）。③ **设备能力**类（保留 2 条无害提示）：`setWindowContainerColor` 仅 PC 形态设备有此 API（syscap Window.SessionManager；phone 报 unavailable 是真实设备差异——已加 deviceType 运行时分支但编译器静态检查仍提示）；`setColorMode` 的 applicationContext 变体同类。**行为回归**：模拟器冒烟——启动尺寸恢复/文件菜单打开/新建无崩溃/保存提示链路（hostContextOf 替换）正常（warn01/warn02）。2026-12-14 画布尺寸持久化（用户要求：保持上次正常退出时的图片尺寸）：新增 `engine/persist/CanvasSizeStore.ets`——`@ohos.data.preferences` 轻量键值存储（沙箱 XML，零权限）：**保存**（`save(context?, w, h)`：putSync+flush 变化即写，任何退出路径——正常退出/进程被杀/崩溃——都不丢）挂接全部三个尺寸变更源：① `ImagePropsDialog` 确定应用（`PaintModel.applyImageSize` 尾部）；② 画布控制柄拖拽（`CanvasResizeCommand.apply/revert`，undo/redo 均跟随最新值）；③ 打开图片换文档尺寸（`ImageDocument.applyDocument`）与新建重置（`newImageDocument`——显式回到默认 1152×648）。**恢复**：`EntryAbility.onCreate` 在 UI 创建前 `load` 读取并直接写 `paint.canvasW/H`（PaintState 单例此刻尚未被视图消费，视图零改动感知恢复值）；同时注入应用级 Context（`StoreContext.appContext`——模型/命令层取不到组件 Context，`save` 无参时兜底用）。**值域防护**：读取钳制 1..10000（与 applyImageSize 一致），非法/缺省回落默认。模拟器实测：Ctrl+E 改 96×48 → force-stop 重启 → 状态栏保持「96 × 48像素」（persist01）→ 菜单新建 → 回 1152×648（persist03）→ 再重启 → 保持「1152 × 648像素」（persist04，新建重置同样持久化）。**注意**：函数签名变化——`newImageDocument/requestNewDocument` 增加 `context: common.Context` 参数（调用方 KeyboardShortcuts/CommandMenus/SaveChangesDialog 三处同步）。**坑（用户实测）**：`Ctrl+N` 被模拟器劫持不透传应用（sendkeys 注入无效），新建走菜单路径验证；自动化验证 Ctrl+N 不可用。

2026-12-14 铅笔工具改**硬像素渲染**（用户反馈：原版铅笔非常锐利，最细 1px 时可精确编辑单个像素，与画笔工具的平滑不同）：`RendererRegistry` 的 `pencil` 渲染器弃用矢量描边（`baseStroke`，带 AA 圆头），改为 `pixelStroke()`——① 路径点 `floor` 吸附文档像素网格（光标落在哪个像素就画哪个）；② 相邻采样点间 **Bresenham 像素连线**（经典像素阶梯，无插值）；③ 每个线点盖**硬圆图章**（`pixelStamp`：距中心²≤(w/2)² 的像素，w=1 时恰好单像素）；④ 全部像素 `Set` 去重后逐个 `fillRect(x,y,1,1)`——轴对齐整数矩形在位图变换 (1/密度) 下精确覆盖整数物理像素、**光栅零 AA**，且每像素只画一次（半透明笔画均匀无叠加加深）。橡皮（`pencil:eraser`）与 9 种画笔（`brush:N`）**保持平滑 AA 路径**（对齐原版差异：笔刷柔和、铅笔锐利）。模拟器验证（用户手动确认正常）：对角线拖拽呈纯黑/纯白阶梯边缘，扫描统计中间灰像素=0（旧 AA 路径为大量 80~190 灰阶）。

2026-12-14 渲染架构改为**位图显示管线**（用户反馈：画笔笔迹放大后显示平滑无像素锯齿，图片却正常——因为图片走 drawImage+imageSmoothingEnabled=false 最近邻，笔画走矢量重绘+AA，两条管线不一致；原版画图所有内容都住在文档分辨率 DIB 位图里，缩放=位图最近邻重采样）。**新架构**：① `engine/render/DocumentBitmap.ets`（新文件）——文档分辨率离屏位图（OffscreenCanvas(w/d, h/d) vp + setTransform(1/d)，1 文档像素 = 1 位图物理像素），`ensure()`（尺寸不符重建返回 true）+ `snapshot()`（getPixelMap 1:1 快照）；`RenderContext.instance.ctx` 恒指向该位图——**命令（笔画/填充/图片/文字/选区操作）的渲染目标从屏幕 Canvas 换成文档位图，落笔即像素**；② `engine/render/MainCanvas.ets`（新文件）——屏幕主画布只做「快照 → imageSmoothingEnabled=false drawImage 拉伸到 W×zoom、H×zoom」最近邻投递（快照失败兜底回旧矢量直绘）；③ `Preview.ets` 重写——活跃笔画+浮动选区先画进**同尺寸预览位图**再 `transferToImageBitmap()`（失败退 getPixelMap）最近邻投屏，编辑态与提交态任何缩放下逐像素一致（放大同样呈现锯齿）；④ `PaintCanvasArea`：aboutToAppear 注入 screenCtx（不再直接设 RenderContext.ctx）；Canvas.onAreaChange 分流（ensure 重建→全量重放 / 纯缩放→只重投）；`replayAll()` 重放目标改为文档位图；⑤ `CanvasResizeCommand` apply/revert 显式置 needsReplay（undo/redo 后由 onHistoryChange 触发 ensure→重放，不再依赖 onAreaChange 时序）；⑥ `FillCommand`/`ClickTools.pickColor` 改读 `paint.canvasW/H`（旧代码读 `RenderContext.instance.canvasW` 恒为初值 1024×768 的潜伏 bug）；⑦ `SelectionFloat.begin()` 的 getPixelMap 不再乘 zoom（渲染目标是位图，vp 坐标即文档像素）；⑧ `CanvasExporter` 重写——直接合成 DocumentBitmap 快照（白底+1:1 叠加），**不再重放命令栈**（导出=所见即所得，与屏幕同源）。**效果**：800% 放大下铅笔点呈 5.5×19 文档像素×8 的硬方块阶梯锯齿（bp_run21 特写），100% 下与旧矢量直绘逐像素等价（同 AA 级），800%↔100% 来回缩放内容无损（2118 暗像素不变），撤销/重做/Ctrl+E 改画布尺寸全量重放正常。**验证截图**：shots/bp_run20_zoom800（800% 状态栏+放大黑点）、bp_run21_dotzoom（锯齿特写）、bp_run22_back100（100% 内容保留）、bp_final1_line/final3_back100（笔画无损往返）、bp_final4_undo（撤销清空）、bp_run18_small/bp_run19_dot（64×32 小画布+画点）。**遗留观察（未定位，疑似与本次改动无关）**：2040 物理宽窗口（L0 全展开档）下画布点击无响应（铅笔选中但落点无效果），1600 宽（L2 档）一切正常——坑 39 记录。**调试技巧**（用户建议）：把画布尺寸属性改小（Ctrl+E 设 64×32）可快速放大验证像素级行为。

2026-12-13 画笔组拆分按钮（用户要求：对齐选择组交互——点主按钮只切工具，点底部箭头才开菜单）：`BrushGroup` 展开态重构——原 `DropButton`（图标+箭头一体、点击 toggle 弹窗）拆为 **IconButton(38×38, 点=`paint.setTool(Brush)` 不弹菜单) + 独立下拉箭头条(38×18, 点=toggle 弹笔刷样式菜单)**，与 SelectGroup 完全同款布局与 bindPopup 挂法（箭头条链 bindPopup，Placement.Bottom/autoCancel/毛玻璃）；折叠态(L3+) CollapsedItem 改为纯开菜单（选中笔刷即切工具，不再 toggle 切工具）；`pick()` 保持选笔刷+切工具+关菜单。验证（2in1 宽窗 2400×1300）：点选择工具切走 → 点画笔主按钮：画笔选中态（蓝框）且**菜单不弹** → 点箭头条：9 笔刷菜单弹出 → 选毛笔：菜单关闭、画笔工具保持、画布可画毛笔笔迹（bs01..bs09）。教训：改完只 build 不 install 会用旧包验证出假结果（首测"主按钮弹菜单"实为旧代码）。

2026-12-12 通用尺寸 token 资源化（用户提议）：新建 `entry/src/main/resources/base/element/float.json`，四个设计 token——`paint_radius_control=4`（控件圆角，替换 19 处字面量：按钮/输入框/复选框/组合框/菜单胶囊/弹层行）、`paint_radius_card=8`（卡片/对话框/弹层容器，3 处）、`paint_radius_slider_card=16`（浮动滑条卡片，3 处）、`paint_font_body=14`（控件正文字号，19 处），共 44 处 `$r('app.float.paint_*')` 引用、覆盖 18 个文件。**有意保留字面量**：ThumbnailPanel 面板卡片圆角 4（dump CornerRadius 为空，注释说明）、2 处 SymbolGlyph `fontSize(14)`（图标尺寸非正文字号）；**不抽的值**：各组件 dump 私有几何（行高 33/37、内边距 25/24 等出现频次低且语义组件绑定）与参与算术的数值（Resource 不能做加减，如 HEADER_H+PAD_V）。AGENTS.md 新增「UI 尺寸资源」节：新增 UI 优先引用 token、禁止再写对应字面量。验证：构建通过；模拟器冒烟——主界面（滑条卡片/菜单胶囊/Ribbon）与映像属性对话框（卡片圆角 8/按钮输入框圆角 4/正文 14）渲染与改动前一致（res01..res04）。

2026-12-12 全屏改为查看模式（用户要求，对齐原版逻辑）：全屏=纯展示——① **工具全隐藏**：左侧浮动滑条、画布滚动条（纵/横）、画布缩放控制柄在 `PaintCanvasArea` 按 `!paint.fullscreen` 条件渲染（标题栏/命令栏/功能区/状态栏/文本格式条/缩略图本就随全屏隐藏）；② **画笔不响应**：`Index` 根 Stack 在全屏时挂透明拦截层（`hitTestBehavior(Block)`，与 DialogFrame 拦截层同款）盖住画布，画笔/工具/滚动条手势全部到不了画布；③ **点击界面自动退出**：拦截层 `onClick → AppWindow.setFullscreen(false)`，Esc/F11/查看菜单退出路径不变；原「顶部中央浮动退出按钮」删除（点击退出取代，对齐原版无此按钮）。对话框（保存提示等）渲染在拦截层之后仍可正常交互。实测（2in1 模拟器，uinput F11=2100 进全屏）：进全屏后画布铺满整屏、仅剩笔迹内容、无任何工具 UI；全屏内 swipe 画不出新笔迹且触发退出、退出后界面完整恢复、原笔迹无损（fs_view01..05）。附带：本次 sendkeys.ps1 物理键盘注入 F11 未生效（模拟器长跑后宿主键映射疑似退化），改用 `uinput -K -d 2100 -u 2100`（真实 F11 键码）验证通过。

2026-12-12 缩略图改对齐原版布局（用户反馈：原版非浮动、右侧单独占位、滚动条在面板左侧）：`ThumbnailPanel` 增加 `@Param docked` 双形态——**停靠态**（2in1/平板）：`Index` 画布区改为 `Row{ PaintCanvasArea(layoutWeight 1) + ThumbnailPanel(docked) }`，面板在画布右侧**单独占布局空间**（画布收缩、滚动条留在面板左侧，对齐原版 AppChrome 右列），外边距 上12 右12 下12（dump Margin 0,12,12,12），卡片高随画布区、宽 = 窗口宽 35%（上限 460 对齐 dump、下限 160 防极窄窗）；**浮动态**（手机）：保留原右上浮动卡片（根 Stack position 挂载、点击穿透），`Index` 按 `deviceInfo.deviceType`（'2in1'/'tablet' = 停靠，其余 = 浮动）分流，手机暂不测试。`PaintState` 新增 `@Trace windowW`（Index 根 Stack onAreaChange 上报窗口内容区宽——停靠宽度按窗口而非画布视口分配，避免面板开着时 viewportW 收缩形成反馈环）。卡片外观/头部/内容/刷新机制两态共用不变。模拟器（2in1）实测：菜单开关 → 面板停靠右侧画布收缩、画笔迹实时同步进缩览、X 关闭画布复原（用户手动确认工作正常；th06..th08）。附带发现：本窗口尺寸下无障碍树不含面板节点（缩略图 Text 未上报），自动化定位面板控件需像素扫描。

2026-12-12 查看菜单「缩略图」落地（对齐 `UI_Dump\缩略图.txt/.png` 的 PaintUI.ThumbnailPanel）：新增 `view/ThumbnailPanel.ets`——画布区右上浮动卡片（宽 460、窄窗收缩至 ≥320；半透明白底 `paint_thumbnail_bg #80FFFFFF` + 1px `paint_thumbnail_border #EBEBEB` 描边 + 阴影，均对齐 dump），头部 = 标题「缩略图」14fp + 右上 X 关闭（PanelContentWithHeader 语义），内容 = 当前文档**全幅缩览**（等比、完整可见、居中，上下 24 留白；用户明确：纯图片全图、无导航/视口矩形）。刷新机制：`history.subscribe` 订阅命令栈变化（落笔/撤销/重做/清空）→ `renderDocumentPixelMap()` 重导出（签名 = 画布尺寸×命令数，相同跳过；导出中合并并发；>640px 宽先 `pm.scale` 降采样防万级像素画图驻留显存），`aboutToDisappear` 退订。为此 `CommandHistory` 的 `subscribe` 改为返回订阅 id（`Map<number,fn>` 存储 + `unsubscribe(id)`；PaintCanvasArea 原调用忽略返回值不受影响）。`PaintState` 新增 `@Trace thumbnailOpen`；查看菜单「缩略图」从 disabled 改为可点开关；`Index` 根 Stack 挂载（`!fullscreen && thumbnailOpen`，position 右上 = viewportW-卡宽-12 / ribbonBottom+8，卡片外点击穿透可继续绘图，全屏时随 Ribbon 隐藏）。已知限制：图像属性对话框改画布尺寸（applyImageSize 不走命令栈）不触发缩略图刷新，需关开面板或下一次落笔才同步。验证：模拟器手动测试通过（面板开关/内容随绘制刷新/X 关闭）；自动化点击菜单项时发现 **bindPopup 弹层打开时无障碍树退化为空节点**（此前文件菜单可读，本次不可读），坐标验证改用像素扫描——菜单行高 33vp=66px 需乘 density 2（th01..th04）。

2026-12-12 新建/打开图片增加保存提示对话框（对齐原版：有未保存修改时先弹「是否要保存?」）：退出专用的 `SaveChangesDialog` 泛化为「保存提示 + 待办动作」——`PaintState` 的 `exitPromptOpen` 改为 `savePromptOpen` + `@Trace savePromptAction`（'exit' 退出 | 'new' 新建 | 'open' 打开；每次开框前必须显式设置，取消/Esc 后复位 'exit'）。新增 `engine/image/ImageDocument.ets`：`newImageDocument()`（resetDocument+history.clear+resetSaveTarget+标题复位，从 CommandMenus 的 doNew 下沉至此）、`requestNewDocument()` / `requestOpenDocument()`（modified=true 时设 action 并开框，否则直接执行）。`SaveChangesDialog` 的「保存」在保存成功后、`performPending`（先取好 context/ui，对话框摘除后仍可用）执行待办动作；「不保存」直接执行；「取消」/Esc 只关框（Esc 链首行同步改名）；保存取消/失败留在当前文档不执行待办动作（原版语义）。三个入口全部接线：文件菜单 新建/打开 走 request*（打开/退出先 `onAction()` 关菜单避免系统选择页盖弹窗）、快捷键 Ctrl+N（原 `history.clear()` 裸清空改为 requestNewDocument——Ctrl+N 此前根本不弹提示直接丢内容）与 Ctrl+O、标题栏关闭与文件→退出设 action='exit'。模拟器实测（物理键盘 + devecocli 点击，shots/sp01..sp21）：① 新建→提示弹出→取消：笔迹保留；② 新建→不保存：画布清空+标题复位；③ 打开→取消/Esc：笔迹保留；④ 打开→不保存：系统选择器正确拉起；⑤ 打开→保存：系统保存框弹出（无标题.png）→取消后留在当前文档、笔迹完整；⑥ 新建→保存→取消保存框：不执行新建；⑦ Ctrl+O 物理键盘：提示弹出、取消后笔迹保留。**环境限制**：模拟器系统层把 Ctrl+N 拦为「进入通知中心」（快捷键面板证实），应用收不到该组合键，Ctrl+N 快捷键路径需真机验证（菜单路径已过）。

2026-12-12 全屏改为真全屏（用户要求，"窗口全屏"→铺满整屏）：新增 `engine/window/AppWindow.ets` 统一全屏切换——进入=不带参数的 `maximize()`（SDK 默认 `MaximizePresentation.ENTER_IMMERSIVE`，窗口沉浸铺满整屏、系统标题栏/任务栏仅悬停热区显示；此前只隐藏应用内 UI、窗口仍浮动在桌面）；退出=`recover()`（恢复进入前的浮动窗口尺寸位置，已是浮动则无动作）。标题栏最大化按钮是另一套语义（EXIT_IMMERSIVE 普通最大化），互不干扰。`paint.fullscreen` 只由 `AppWindow.setFullscreen` 置位，三个触发点（F11/Esc 快捷键、查看→全屏菜单、顶部浮动退出按钮）全部改走它。五条路径实测（物理键盘 + 菜单/按钮点击）：F11 进真全屏→F11 退、F11 进→Esc 退、查看菜单进、浮动按钮退，窗口均正确铺满整屏/恢复浮动（shots/fs01..08）。附带：菜单行点击坐标估算必须乘 density 2（行高 33vp=66px，首测漏乘导致点空）。

2026-12-12 快捷键重构 + 修复三处「物理键盘永不触发」的潜伏 bug：Index 的 onKeyEvent 逻辑抽出为 `engine/input/KeyboardShortcuts.ets`（Index 仅转发 `KeyboardShortcuts.handle(e, context, ui)`，191→134 行）；新增 `engine/input/KeyMap.ets` 键码↔按键名映射表（依据 SDK `@ohos.multimodalInput.keyCode`，键码全部引用 `@kit.InputKit` 导出的 `KeyCode` 枚举成员、零手写数字；标准键盘 112 键分组：修饰/字母/数字/F1-F12/导航/标点/小键盘；`KeyMap.nameOf(code)`/`codeOf(name)` 双向查询）。结构：`handleCtrl`/`handlePlain` 均为 keyCode switch 分发（新快捷键=加一个 case）；Esc 优先级链抽为 `handleEsc()` 卫语句表——一行一规则（条件→动作→止），顺序即优先级（对话框>全屏>文字编辑>浮动选区>选区）。**实测背景**：在 onKeyEvent 临时加 hilog 后用物理键盘（新工具 `tools/sendkeys.ps1`，keybd_event 注入 PC 键盘、支持 Ctrl/Shift 组合）与 uinput 注入对照，确认 `KeyEvent.keyCode` 即 KeyCode 枚举值（F11=2100、Esc=2070、F5=2094、Z=2042、A=2017），`keyText` 是枚举成员名（'KEYCODE_Z'）而非字符——旧代码三处 bug：① F11 判断写成 2094（实为 F5）；② Esc 判断写成 66（非枚举值，uinput 注入 66"能触发"属伪验证，物理键盘永不触发）；③ Ctrl+字母按 `keyText==='z'` 比较（实际 keyText='KEYCODE_Z'，Ctrl+Z/Y/N/O/S/E/A 全部失效）。修复后全部改 `e.keyCode === KeyCode.KEYCODE_*` 枚举比较。物理键盘回归实测：F11 全屏切换、Esc 退全屏/关图像属性对话框、Ctrl+Z 撤销（画笔迹→像素对拍消失）、Ctrl+Shift+Z 重做（笔迹恢复）、Ctrl+E 开图像属性、Ctrl+A 全选（切选择工具）+Esc 取消选区，全部生效；卫语句版二次回归：Ctrl+E→Esc 关对话框、F11→Esc 退全屏（shots/keymap_01..23）。AGENTS.md 坑 19 已重写（旧结论 F11=2094/Esc=66 作废）。

2026-12-11 修正画布缩放「拖动过程对称显示」bug（用户反馈）：预览虚线框此前是画布 Stack 的普通子节点（未加 position），Stack 默认居中 → 拖动任一边时虚线框在旧画布内**居中**出现、左右/上下两边同时变化（最终尺寸正确但过程错误）。修法：预览框按手柄锚点定位——previewOffsetX/Y()：左/上柄拖动时 x=(canvasW-预览W)*zoom、y=(canvasH-预览H)*zoom（锚定右/下边不动），右/下柄为 0；.position({x,y}) 后拖左边只动左边、右边保持。用临时固定 
esizeHandle=3, canvasResizeW=canvasW+200 验证：虚线右缘与画布右缘重合、只向左扩展（shots/prevdbg）；正常拖动与尺寸落库回归通过。

2026-12-11 画布控制柄缩放进入历史（可撤销/重做）：新增 ngine/commands/CanvasResizeCommand.ets（apply=切到新 canvasW/H 并清选区，revert=恢复旧尺寸；重绘由 Canvas.onAreaChange→replayAll 完成），PaintCanvasArea.commitCanvasResize() 不再直调 pplyImageSize，改为 history.execute(new CanvasResizeCommand(旧W,旧H,新W,新H))。实测 50%：拖右下柄 1152×648→1346×784，撤销回 1152×648、重做回 1346×784；先画线再缩放后撤销缩放，线保留且尺寸回退（shots/hr01_undo_draw、hr02_undo_resize_keeps_stroke）。

2026-12-11 画布控制柄外观修正（用户反馈）：改为与原版一致的**白底 + 1px 黑边** 7×7 方柄（此前是深灰实心），且**完整显示在画布外侧**（左/上柄内边缘贴画布边：x=-7 或 y=-7；右/下柄从画布边开始），不再压住绘图区。实现坑：句柄作为画布 Stack 的子节点画在父 bounds 之外，渲染可见但**收不到触摸**（canvas 的 PanGesture 命中不到）→ 画布柄拖动改由外层 Scroll.onTouch 接管：用视口坐标按「画布居中矩形 ±3.5」算 8 个柄位置，命中后进入 dragMode=2（预览虚线、松手 applyImageSize）。实测：右下柄外侧拖动 1152×648→1346×784、左上柄外侧拖动→1402×841；选区柄缩放回归正常（shots/hd07_outside、hd09_resized3、hd11_corner_zoom、hd10_sel_check）。

2026-12-11 控制柄可拖动（选区 8 柄缩放 + 画布 8 柄调整画布大小）：交互统一走 PaintCanvasArea 的 priorityGesture(PanGesture) 状态机 dragMode（0=工具、1=选区缩放、2=画布缩放）。按下时先用 
earestHandle() 命中（屏幕半径 10vp，换算到画布逻辑 10/zoom）：选区激活时测 8 个选区句柄（selectionHandlePoints），无选区时测 8 个画布句柄（canvasHandlePoints，画布逻辑 0/中线/边）。**选区缩放**：记录起始矩形与句柄索引，拖动中实时 pplySelectionResize()——按句柄移动对应边、对角/对边为锚点，clamp 到画布且最小 2×2，最后 paint.setSelectionRect（状态栏/覆盖层同步）。**画布缩放**：拖动只更新虚线预览 canvasResizeW/H（画布左上角为锚点，左/上柄反向），松手 paint.applyImageSize(w,h,'px',paint.dpi) 统一改尺寸（清选区、标脏）；拖动超过画布时预览可见。画布句柄改为**8 个显式 Rect 节点**（@Builder 带参连续调用会叠成一个的坑），中心跨在边框上（-3.5 / 边-3.5），有选区时隐藏。实测 50%：8 个画布句柄齐全、拖右下柄 1152×648→1350×789（状态栏同步）；绘制后框选 627×418，拖右下载荷外扩→832×573（句柄随新框重排）（shots/hd02_handles8、hd03_canvas_resized、hd05_sel、hd06_sel_resized）。

2026-12-11 点画布外空白区自动取消选区：在 PaintCanvasArea 的 Scroll 上加 onClick——仅当画布完整小于视口（cw<=viewportW && ch<=viewportH，即四周存在灰底空白、无滚动）时，按居中矩形 left=(viewportW-cw)/2, top=(viewportH-ch)/2 判断点击是否落在画布外；在画布外则 SelectionFloat.cancel()+Preview.clear()（若有浮动）并 paint.clearSelection()。不用全局坐标/滚动偏移，避免滚动后坐标失效；画布内点击由画布自身 onClick 处理（即便事件冒泡到 Scroll，矩形判断也会放行）。实测 50% 缩放下框选后点下方灰底空白：选框/句柄消失、状态栏选区尺寸清空（shots/bc09_sel2、bc10_cleared2）。

2026-12-11 透明选择（选择工具菜单项落地）：语义按原版——**默认（关闭）移动选区时连同白色背景一起搬运**，开启后只搬像素、白底透明（移动块不再遮挡下层内容）。实现关键：画布 getPixelMap 得到的是**透明底**像素（白色来自 Canvas 组件背景），所以默认行为需要在 SelectionFloat.begin() 捕获后调 lattenToWhite()：逐像素按 src over white 展平（
gb + (255-a)、=255），预乘/直通 alpha 两种布局结果一致；开启 paint.transparentSelection 则保留原始 alpha。仅处理 4 字节/像素（RGBA/BGRA），其他格式跳过；读写失败退化为透明搬运。
eadPixelsToBufferSync/writeBufferToPixelsSync + getBytesNumberPerRow 按行处理（行可能有 padding）。实测 2400×1400：同一段竖笔画跨过横线移动——关闭时横线在选区宽度内被白块整段遮住（缝隙 1331–1570 仅剩笔画交叉处），开启时横线在选区白底区域完整可见（无缝隙），见 shots/ts02_off_gap、ts03_on_intact、ts05_on_clean、ts06_off_clean。

2026-12-11 选择工具菜单（对齐 `UI_Dump\选择.txt/.png`）：`view/ribbon/groups/SelectGroup.ets` 重写——展开态（L0）= 矩形选择图标按钮（点=选工具）+ 下方 38×18 下拉箭头条（点=弹菜单，`bindPopup` `Placement.Bottom`，@Builder 方法引用，坑 18 同源）；折叠态（L1+）= `CollapsedItem` 包 `Stack` 链同一 `bindPopup`。菜单内容 `SelectMenuRow`（面板 176vp、行宽 174、图标槽 20×20 @x30、文字 14fp @x58、快捷键 12fp、行内左/右 17/14；行高按 dump：矩形/自由格式 30、透明选择 28、其余 33）：**矩形**（现役项 = 左侧 3×16 强调色胶囊 + `#09000000` 淡底 + 4vp 圆角，无右侧对勾，条件 `paint.tool===Select && paint.selectionMode===0`；胶囊用 `Stack` + `position({x:5,y:(rowH-16)/2})` 覆盖，不挤动图标/文字列）/ **自由格式**（灰化，未实现）/ 分隔线（原版自由格式与全选之间 1 条，宽度随行延伸到两端）/ **全选** Ctrl+A / **反向选择**（灰化，未实现）/ **透明选择**（左侧 12×12 对勾，状态位 `paint.transparentSelection`）/ **删除**（无选区时灰化，快捷键列显示「删除」）。新增 `engine/selection/SelectionCommands.ets`：`DeleteSelectionCommand`（apply=选区 fillRect 白，revert=`history.needsReplay`）、`selectAllPixels()`（setTool(Select)+setSelectionRect 全画布）、`deleteSelectionContent()`（history.execute；删除后**保留选区框**，可连续删除/撤销）。`PaintState` 新增 `@Trace selectionMode`(0 矩形)/`@Trace transparentSelection`；`Index` 的 ctrlDown 分支新增 `Ctrl+A → selectAllPixels()`（keyText 形式，uinput 无法注修饰键，待真机验证）。菜单图标资源：`paint_select_all.svg`/`paint_invert_selection.svg`/`paint_delete_selection.svg`（explorerSVG `windows.selectall/invertselection/ribbondelete.svg` 去色：`#555`、`#0078D4`→`#1B1B1B`，`#FAFAFA`→`#FFFFFF`）。实测 1000vp 与 1200vp 两种窗口：折叠/展开入口均能弹菜单、全选后整画布黑白蚂蚁线+句柄+状态栏 `1152 × 648像素`、菜单里「删除」随选区出现变可用、删除后内容清空且撤销可完整重放恢复、矩形项当前方式显示胶囊+淡底、透明选择勾选后重开保持（shots/sm05_menu2、sm06_menu_after_all、sm07_deleted、sm08_undo、sm09_trans、sm11_L0_menu、sm14_crop）。待办：透明选择目前仅状态位（画布白底无 alpha 层，暂无可视差异，等浮动选区支持透明重绘）；自由格式/反向选择灰化待实现；Delete 键尚未接线（菜单已可用）。

2026-12-11 画布插值改最近邻：`PaintCanvasArea` 的 `aboutToAppear` 与 `replayAll()` 里对主画布/预览层 `ctx.imageSmoothingEnabled = false`（`CanvasRenderer` 基类属性，默认 true），`CanvasExporter` 离屏上下文同步设置。目的：放大精确编辑像素时不模糊、省平滑采样开销。实测 400% 缩放下选区移动后的像素图边缘为最近邻块状（1 源像素 = 4 物理 px，边缘灰度按 217×4、102×4、76×8 块重复，shots/nn08_scrollleft、nn09_crop）；1:1 重放与导出不受影响（无缩放时本就无插值）。

2026-12-10 选区（第一版）：新增 `engine/tools/SelectTool.ets`（注册到 `AllTools`）+ `view/SelectionOverlay.ets`。语义：选择工具拖拽出矩形选区（拖动中实时显示）、框外单击重新框选、框内按下拖动**移动选区框**（暂不移动像素）、Esc/框外单击取消；状态栏中栏显示 `W × H像素`，新文档/打开图片/改画布尺寸时自动清空。选区状态在 `PaintState`：`selectionActive/selX/selY/selW/selH`，`setSelectionRect`（clamp+<2px 自动清除）/`moveSelectionTo`/`clearSelection`/`selectionText`；**切换工具统一走 `paint.setTool()`（14 处调用已改）→ 离开选择工具时自动取消选区**（原版行为）。覆盖层为声明式（全尺寸 Stack + `hitTestBehavior(Transparent)` 事件穿透）：1px 虚线选框 + 8 个 7×7 白底黑边句柄 + 上缘外侧 20×20 旋转手柄（新增资源 `paint_selection_rotate.svg`，取自 explorerSVG `windows.refresh.svg` 去色 #1B1B1B）。实测 1600×1300：框选后句柄/旋转手柄/黑白选框齐全、状态栏显示 `206 × 104像素`；框内拖动可移动选区框；Esc 与框外单击均能取消（shots/sel01_create、sel02_handles、sel03_move、sel04_esc、sel05_clickout、sel06_final）。**选框可读性/旋转按钮（用户反馈）**：原单层黑色虚线在黑画布上完全不可见 → 改为「白色实线打底 + 黑色虚线叠加」组成黑白相间 ants（白底上呈黑虚线+白间隙，黑底上呈白点+黑间隙）；旋转手柄加 22×22 白色圆底（18×18 图标），深色内容上也清晰。实测：整画布填充黑色后框选，选框呈白点、旋转按钮白圆底可见；白底上呈黑虚线（shots/sel08_dark、sel08_zoom、sel09_white、sel09_zoom）。2026-12-10 迭代：**拖动创建选区时不显示句柄/旋转按钮**（`paint.selDrafting`，松开后恢复），"移动选区内容"落地——框内拖动 = 真正移动像素（`engine/selection/SelectionFloat.ets`：首次移动才 `getPixelMap` 捕获，预览层画「原位白底 + 目标位置像素图」，松开提交 `MoveSelectionCommand`（原位填白+drawImage，撤销走全量重放），选区框随内容移动；capture 失败退化为只移动框）。实测：选中两条交叉笔迹后拖动，内容随框移动、原位留白，缩放触发重放后位置保持（shots/fn01_selected、fn02_moved、mv02_moved、mv03_replay）；句柄隐藏用「临时把 `drafting` 固定 true」验证过只显示虚线框（shots/df01）。待办：裁剪/删除、复制/剪切/粘贴、全选 Ctrl+A、反向选择、透明选择、旋转/缩放句柄拖拽。

2026-12-10 状态栏「鼠标位置 + 选区大小预留」（`view/PaintStatusBar.ets`，几何对齐 `UI_Dump\状态栏.txt/.png`）：左起 **鼠标位置**（`paint_cursor.svg` 12×12 + 11fp 文本，列宽 100，鼠标不在画布上时文本为空字符串但列宽保留）→ 分隔线（4.8 宽，居中 0.8×20.8 竖线 `paint_divider`）→ **选区大小**（`paint_object_size.svg` 图标 + 空文本，选择工具未实现，只预留位置）→ 分隔线 → **画布尺寸**（`paint_canvas_size.svg` 12×12 + 11fp 文本，列宽 100）→ Blank → 缩放控件。`PaintState` 新增 `@Trace mouseOnCanvas/mouseX/mouseY` + `setPointerPos(x,y)`（clamp 到画布像素并 floor）/`clearPointerPos()`；`PaintCanvasArea` 的 `onMouse`（Press/Move）把组件局部 vp 坐标经 `logical()` 折算成画布像素坐标上报，`onHover(false)` 时清空。状态栏文字色 `paint_text_status` 由 `#9E000000` 改为 dump 的 `#E4000000`；图标 13→12、字号 12→11 一并对齐 dump。验证：临时把 pointer 置为 (152,79) 截图确认格式 `152, 79像素` 与列宽占位（shots/sb_pos），去掉后空白态与参考图一致（shots/sb_blank）；鼠标悬停/移出的实时更新仍需真机鼠标确认（模拟器 uinput 鼠标不可见）。

2026-12-10 鼠标右键 = 另一个颜色（原版左键颜色1 / 右键颜色2 的等价语义）：**左键用活动颜色，右键用「另一个颜色」**，两者互换的规则统一在 `PaintState`——`activeColorValue()/alternateColorValue()/primaryColor(secondary)/secondaryColor(secondary)`（主色=笔画/轮廓/文字，副色=形状填充/文字背景）与 `setAlternateColor(hex)`（右键取色写入非活动槽，不改活动色）。`ToolEvent` 新增 `secondary: boolean`；`FreehandTool`（铅笔/画笔）、`ShapeTool`（轮廓+填充互换）、`FillTool`、`PickerTool`（右键写入另一个颜色槽）、`TextTool`（文字颜色互换,背景用互补副色，`paint.textSecondary` 持久化到提交）全部按 `ev.secondary` 取色；橡皮恒为白色不受影响。画布侧（`PaintCanvasArea`）：`onMouse` 记录 `mouseRight/lastRight`；**右键拖动完全由 onMouse 的 Press/Move/Release 驱动**（不依赖 PanGesture 是否响应鼠标右键），在此期间 `rightDrawing=true` 让 Pan 手势回调直接 return 防重复；单击类工具（新增 `ToolHandler.isClickType()`，填充/取色/文字覆写为 true）在右键**按下**即执行 `onClick`（右键不保证触发 onClick），并用 `suppressClick` 吃掉可能随之而来的右键 onClick 防重复落笔；画布点击逻辑抽成 `tapAt()`（文字编辑框外先提交）供左键 onClick 与右键共用。实测限制：**本机模拟器无法注入鼠标右键**（`uinput -M` 报 `Mouse is invisible`，鼠标点击事件不派发），故用临时把 `mouseRight` 强制为 true 的方式验证取色链路——活动色=黑、颜色2=红时，触摸/左键路径画黑色、强制右键路径画红色（shots/rc_final_left、rc_temp_secondary）；右键鼠标事件本身需在真机/可见鼠标环境下人工确认。坑：`MouseEvent` 的 `x/y` 是组件局部 vp 坐标（同 ClickEvent），`button/action` 才是按键信息；`ClickEvent` **没有** button 字段。

2026-12-10 对话框过矮时可滚动（`view/widgets/DialogFrame.ets`）：卡片根 Stack `onAreaChange` 上报可用高度 `availH`（实测含 expandSafeArea 扩展，窗口 380vp 报 400vp；本机最小窗口内容高 600px≈300vp），卡片 `.constraintSize({maxHeight: availH-48})`（48 = 12 视觉留白 + 抵消安全区扩展）；内容区包 `Scroll`（`BarState.Auto`、`EdgeEffect.None`），`Scroll.constraintSize.maxHeight = availH-48-标题实测高-页脚实测高`（`headerH`/`footerH` 由各自 `onAreaChange` 实测、均为布局坐标不受 `.scale()` 影响）。**关键坑**：① Column 子项默认 `flexShrink=1`，内容超高时**页脚 Row 会被压缩**（20vp 上下内边距被挤掉、按钮贴卡片底边），且 `onAreaChange` 把压缩后的高度反馈进限高公式形成"越算越小"的循环 → 标题/页脚必须 `.flexShrink(0)`，只让内容 Scroll 受 maxHeight 约束；② 试过把卡片换成 `Flex(Column)` 让 Scroll `flexShrink(1)` 收缩，结果 **Flex 会把卡片拉满到 maxHeight**（保存提示这类短内容对话框底部出现大片空白）→ 保留 Column 方案；③ 限高公式不能按 `contentScale` 折算（父 Stack 会把卡片再压到 availH，折算会把页脚裁掉）。`EditColorsDialog.computeScale` 改为**只按宽度缩放**（`min(1,(viewportW-24)/CARD_W)`，去掉原 `viewportH+310` 高度估算），高度不足交给框架滚动。实测：1400×760（380vp）映像属性内容滚动、页脚上下留白完整、滑到底可见「图像大小」；1400×600（本机最小 300vp）编辑颜色与保存提示页脚留白均完整、内容可滚；1600×1300（650vp）两对话框与改动前外观一致、无滚动条（shots/v3_props380、v3_props_bottom、v3_colors300、v3_colors_tall、v4_props_tall、v2_save380）。

2026-12-09 折叠态调色板补前景/背景色圈（用户反馈）：浮层左侧补上 Color1/Color2 两个圈，尺寸/描边/选中态与展开态完全一致——前景 30×30（内 24 圆、activeColor=1 时蓝底+蓝描边），背景 24×24（内 18 圆、activeColor=2 时蓝底+蓝描边），点击分别切换 activeColor；palette 右移、面板宽 314→352vp；同时移除浮层色块的活动色环（只由左侧前景/背景圈显示选中，避免重复）。**第三行自定义色槽对齐/间距修正**：第三行并入色板 Column（row1/row2/row3 同列、`space:6`），首槽自动对齐色板首列，且 row2→row3 间距与 row1→row2 一致（6vp）。此前第三行拆成独立 Row 加 `margin/left padding`——既因外层 Column 默认水平居中把整行推偏约 23vp，又因第一行高度取前景/背景列 60vp（色板仅 46vp）导致 row2→row3 实际间距约 20vp。实测：初始前景黑环+背景空圈；点背景圈蓝环移到背景圈；点红色后背景圈变红，重开浮层颜色保留且色板不重复描环；第三行 10 槽与上两行首列对齐（shots/colorfix_04_final、colorfix_05_color2、colorfix_06_color2red、colorfix_07_row3）。

2026-12-09 适应窗口大小：状态栏原 rotate 按钮改为「适应窗口大小」——图标用 PaintIcons 字形 E45E（括号+空心圆）为默认态，E45D（实心圆）叠加为激活态（`IconButton` 新增 `iconOverlay`/`showOverlay` 参数；按钮外 Stack `.bindTips('适应窗口大小')`）。`PaintState` 新增 `@Trace fitView` 与统一入口 `setZoom(v, fit=false)`：状态栏滑条/组合框/±10、菜单放大缩小/100%、图片打开全部走 setZoom（任何手动缩放自动退出激活态）；`zoomFit()` 计算后 setZoom(..., true)，`PaintCanvasArea` 视口变化时若 fitView 则自动重算，窗口最大化/还原保持适配。实测 1400×1100：默认空心图标 → 点击后 zoom 50% 且图标变括号+实心圆 → 点缩小(40%)图标复位空心；fit 激活下滑条拖到 365% 图标仍复位；最大化后自动 120% 且图标保持实心、还原回 50%。tooltip 因模拟器鼠标不可见未实测（bindTips 编译通过）。（shots/fitview_01_default、fitview_02_active、fitview_03_reset、fitview_04_max、fitview_05_restored、fitview_06_slider_reset）。

2026-12-09 折叠态分割线：`PaintRibbon` 中形状组与颜色组之间的 `VDivider` 原本仅在 `collapsed<3` 时渲染，折叠到 L3/L4/L5 后缺失——现改为无条件渲染（注释：折叠态也保留），其余组间分割线条件不变。实测 L4 窗口下 选择/图像/工具/画笔/形状/颜色/Copilot/层 之间 7 条分割线齐全，颜色浮层入口与布局无回归（shots/divider_01_l4）。

2026-12-09 折叠态颜色调色板浮层：`ColorsGroup` 在 `collapsed>=4` 时的 `CollapsedItem` 外包 `Stack` 并链 `bindPopup`（`Placement.Bottom`、白底、圆角 8、autoCancel），点击颜色组图标弹出调色板。新增 `ColorWell` 组件（20×20 单元：18 外环 + 16 内圆；当前活动色 = 白底 + 2px 强调色描边环 + 14 内圆）与 `paletteFlyoutContent` 内容：`PALETTE_ROW1/2` 两行标准色 + `paint.customPalette` 自定义行 + 右侧 40×40「编辑颜色」按钮（关浮层并打开 EditColorsDialog）+ 底部 `GroupCaption`「颜色」；点色块写入当前活动色（color1/color2）、刷新文本预览并关闭浮层，空自定义槽不响应。新增颜色 `paint_color_well_ring #29000000`（白/浅色彩块也可见描边）。实测：1140px（L4）窗口点颜色图标，浮层紧贴按钮下方弹出，两行标准色/自定义空槽/色轮按钮/「颜色」标题完整；选红色后重开，红色带蓝色选中环；色轮按钮打开编辑颜色对话框（shots/colorsfly_01_collapsed、colorsfly_02_popup、colorsfly_04_reopen、colorsfly_06_final2、colorsfly_07_dialog）。

2026-12-09 横向滑条 V2 化：`view/widgets/HSlider.ets` 由 `@Component` 改为 `@ComponentV2`，`getValue/setValue/len/minValue/maxValue/step/fillColor/trackColor` 全部 `@Param`；`hovered/pressed` 由普通字段改为 `@Local`——此前 V1 普通字段赋值不触发重渲染，悬浮/按压时圆点 10→12→8 的动画状态实际不刷新。实测：状态栏缩放条拖动后文本同步（100%→840%）；触摸按住滑块时圆点高度 20px→16px（10vp→8vp）证明按压态刷新生效；状态栏布局/点击/拖动无回归（shots/hslider_v2_idle2、hslider_v2_pressed）。

2026-12-09 状态栏缩放组合框：右下角缩放百分比由自绘 Row 改为 `PaintComboBox` 可编辑组合框（`editable`，聚焦白色+底部 2px 强调色下划线与字号框一致）。`PaintComboBox` 新增 `placement`（本框传 `Placement.Top`，菜单从上方弹出）与 `valueSuffix`（显示 `%`，编辑态隐藏，输入数字不被尾缀干扰）；`PaintStatusBar` 预设值对齐原版由大到小 **1000%、900%、800%、700%、600%、500%、400%、300%、200%、100%、75%、50%、25%、12.5%**（14 项、menuMaxHeight 370=10 行可滚动、选中项淡底+强调色胶囊）；缩放范围相应扩到 **10..1000**（模型 `zoomBy/zoomFit` clamp、滑条 maxValue、+10/-10 按钮）。实测：菜单在上方弹出（bounds 底缘位于状态栏上方）；点选 300% → 文本 300%、滑条回填；编辑框点入显示 `300`（无 %）、退格后键入 `150`+Enter → 150%；滚动菜单选 12.5%；选中 1000% 与再点缩小到 990% 均正常、1000% 时放大按钮灰化；900×620 小窗状态栏不溢出（shots/zoomcombo_01_idle、zoomcombo_02_menu、zoomcombo_03_300、zoomcombo_05_150、zoomcombo_06_scrolled、zoomcombo_11_1000ok、zoomcombo_07_micro）。

2026-12-09 浮动滑条长度自适应：左侧大小/不透明度/填充宽容度滑条原固定 `len: 316`（卡片 366 高），画布区矮于卡片时上下被裁剪。`PaintCanvasArea.sliderLen()` 现按画布区 `areaH` 计算：上限 316，扣除卡片固定占用 50（上下内边距 12+14 + 图标 16 + 图标下间距 8）、上下留白 12、出现横向滚动条时再扣 12，下限 24（略大于 20vp 滑块盘）；`VSlider` 改 `@ComponentV2`，`len/getValue/setValue/fillColor/trackColor` 均为 `@Param`，父级 areaH 变化（含窗口最大化/还原）时长度自动更新。实测：1200×900 窗口 len≈171vp、卡片完整且底缘贴横向滚动条上缘；900×620 极矮窗 len=24vp 仍完整；1500×1400 高窗 len=316 与原版一致；最大化后自动长回 316；拖拽大小滑条到顶仍正常（shots/sliderfix_final_small、sliderfix_micro2、sliderfix_final_tall、sliderfix_maximized、sliderfix_drag）。

2026-12-09 文本格式条选中态/图标：新增 `tools/extract_text_glyphs.py`，按 `UI_Dump\文字编辑.txt` 的 `PaintUI.PaintFontIcon.Glyph` 从 `Assets\PaintIcons.ttf` 提取 7 个 16×16 图标为 SVG（E8DD 加粗 / E8DB 斜体 / E8DC 下划线 / EDE0 删除线 / E8E4 左对齐 / E8E3 居中 / E8E2 右对齐）→ `paint_text_*.svg`；`TextToolbar` 的 B/I/U/S 与三种对齐改用 `TextStyleButton`（16×16 Image，32×32 按钮），选中态按 dump 改为 `#06000000` 底 + 1px `#0067C0` 圆角描边、图标保持正文色（不再用 SELECT_BG 淡蓝底 + 强调色文字）。实测：加粗与居中可同时选中并显示蓝框、图标字形与 dump 一致（shots/tb30_toolbar_new、tb31_bold_on、tb32_center_on、tb33_align_zoom、tb34_style_zoom）。

2026-12-08 组合框组件化：新增 `view/widgets/ComboBox.ets`（`PaintComboBox`），按 `UI_Dump\组合框.txt/.png`（常态/hover/按下三态）与 `UI_Dump\组合框编辑状态.txt/.png`（`IsEditable=1` + 聚焦态）实现——常态填充 `#B3FFFFFF`、四边统一 1px `#29000000`（按钮式，不加深底边）；hover `#80F9F9F9`、按下/展开 `#4DF9F9F9`（与 PaintButton 同一套配色）；可编辑变体聚焦时白底 + 底边 2px `#0067C0`（编辑态）。替换 TextToolbar 字体系列（190×32，普通）与字号（72×32，可编辑：点文字进入编辑、右侧箭头展开、聚焦显示下划线）以及 EditColorsDialog 颜色模式（120×32，普通）；字号列表按原版**限高 370vp（10 行）并可滚动**；菜单行高 37/内边距 5，选中项按 `UI_Dump\选中的菜单项目.txt` 改为 `#09000000` 淡底 + 左侧 3×16 强调色胶囊、文字保持正文色。修复文本格式条浮层 bindPopup 锚点：去掉 `position(x:50%)+translate(-50%)`，改为包裹 Row 仅 `position(y)` 由根 Stack 居中。实测：字号框聚焦出现蓝色下划线；字号浮层限高，初始 8..22、上滑后 14..48，选中 36 回填；选中行可见蓝色胶囊与淡灰底；字体系列浮层点文字或箭头均展开、选 serif 生效；颜色模式浮层正常展开并切 HSV（shots/cb07_size_focus、cb17_scroll、cb18_scrolled、cb20_family、cb24_popup5、cb25_scrolled5、cb29_family_texttap2、cb31_mode_popup、sel04_pill_zoom、sel09_mode_selected）。

2026-12-08 对话框文本框组件化：新增 `view/widgets/TextBox.ets`（`PaintTextBox`），按 `UI_Dump\文本框.txt/文本框hover.txt/文本框激活.txt/文本框.png` 对齐 WinUI 3 TextBox——高 33、圆角 4、字号 14、内边距 10,5,6,6；常态 `#B3FFFFFF` 填充 + 上/左/右 1px `#0F000000` 描边 + 底边 `#72000000` 加深，hover `#80F9F9F9`，聚焦 `#FFFFFF` + 底边 2px `#0067C0` 下划线，文字 `#E4000000`、选区 `#0078D4`。替换 `ImagePropsDialog` 宽度/高度输入（`boxWidth:'100%'`、保留小数）与 `EditColorsDialog` Hex/RGB/HSV 输入（120×33、`numeric` 只收整数）；颜色模式 RGB/HSV 下拉保持原按钮式均匀 1px 描边（用户明确：组合框不加深底边）。实测：两对话框文本框外观/圆角/下划线正常；聚焦宽度框出现强调色下划线、切英寸后回填 9.6/5.4、输入 9.60；编辑颜色 RGB 框键入字母被过滤、键入 12 后红色值/Hex `#0C0000` 同步；hover 因模拟器鼠标不可见未实测（shots/tb02_props、tb03_inputs_normal、tb05_inputs_focus、tb07_unit_inputs、tb14_color_inputs2、tb19_focus_crop）。

2026-12-08 调色板第 3 行空槽修正：空白自定义槽由「白底圆」改为**透明底 + 1px 描边圈**（与调色板底色融合）；删除空槽点击写入当前色的旧行为（此前多点几次会变成黑色/当前激活色），空槽点击现在无动作，只有已填充槽才取色；`PaintState.writePaletteCustom` 随之移除。实测：空槽连点 3 次内部仍为背景色 #F9F9F9；对话框添加颜色后第 3 行首槽正常填充红色、其余保持透明圈（shots/ec56_relaunch、ec57_emptylclick、ec59_filled）。

2026-12-08 功能区补分割线：`PaintRibbon` 在颜色组与 Copilot 组之间补上缺失的 `VDivider`（原版组间分割线）；`VDivider` 新增 `marginH` 参数（默认 7），Ribbon 内统一用 6——补线后 L0 内容宽度仍与原来持平，层组完整可见不溢出（shots/ec53_divider3、ec53_crop）。

2026-12-08 「编辑颜色」对话框（颜色组按钮）：图标修正为原版 `ColorPicker.scale-200.png`（色轮 + 加号，复制为 `paint_edit_colors.png`，无 caret 的 40×40 IconButton）。新增 `view/EditColorsDialog.ets` + `engine/color/ColorUtils.ets`：几何对齐 `UI_Dump\颜色编辑.png/.txt`（卡片 668vp；光谱 256×256 + 当前色预览 44 + 明度竖条 33 + Hex/RGB·HSV 数值区 250；基本颜色 4×12；自定义颜色 4×6）；光谱用 Canvas 线性渐变绘制（水平色相 + 竖直白覆盖=饱和度，明度只由竖条控制），点击/拖动取色；Hex、RGB、HSV 输入联动；确定把颜色写入当前活动色（颜色1/颜色2）。自定义槽选择：打开时自动选中第一个空槽；点槽可选中（有色的槽同时取色）；「+」写入当前选中槽并自动跳到下一个空槽，满 24 槽后从下一位循环覆盖。主调色板第 3 行（`paint.customPalette` 10 槽）与对话框联动：添加的颜色依次出现在调色板最下方一行，满 10 个后从最左边循环覆盖（`paint.addCustomToPalette`/`writePaletteCustom`，空槽点击写入当前色）。ForEach 的 key 必须包含颜色值，否则同槽变色不刷新。取色器样式（2026-12-08 优化）：光谱选择圈改为**单条实线圈**（线宽 2.5/半径 7.5），圈色按圈下背景色亮度自动切黑/白（0.299R+0.587G+0.114B > 0.55 → 黑圈，否则白圈）；右侧明度条扩为原版的 **12vp 圆角渐变条**（当前色→黑），滑块为**嵌在条内的白圆环 + 深色圆点**（外径 18/内点 10，对齐 dump 的 VerticalThumb 18×18 + SliderInnerThumb 10×10）；当前颜色预览条改 4vp 圆角。实测：白底黑圈、深蓝上白圈、黄→黑白渐变条与环内嵌滑块均正常（shots/ec44_final_dialog、ec46_slider_crop、ec48_marker_white、ec49_final_style）。

2026-12-07 对话框按钮组件化：新增 `view/widgets/PaintButton.ets`（`PaintButton`），替换 `ImagePropsDialog`（默认/确定/取消）与 `SaveChangesDialog`（保存/不保存/取消）里的系统 `Button()`。样式按 `UI_Dump\按钮*.txt`+`图像属性.txt` 对齐 WinUI 3：标准按钮填充 `#B3FFFFFF`+1px `#29000000` 描边、hover `#80F9F9F9`、按下 `#4DF9F9F9`（文字转 `#9E000000`）、disabled `#4DF9F9F9`/`#5C000000`；主按钮 `#0067C0`+白字（disabled `#37000000`）；统一高 32/圆角 4/字号 14/左右内边距 11（原版 Padding 11,5,11,6）。底栏用 `weight:1` 在父 Row 内等宽（图像属性 244×32×2、保存提示 3 等宽），「默认」按钮用 `btnWidth:98`。新增颜色 `fluent_control_fill_disabled #4DF9F9F9`、`fluent_accent_fill_disabled #37000000`。实测：两对话框按钮外观/等宽/点击（确定应用尺寸、取消关闭、保存提示取消）全部正常（shots/pbtn02_footer、pbtn02_default2、pbtn04_footer、pbtn06_footer）。

2026-12-07 文字工具栏复选框组件化：新增 `view/widgets/Checkbox.ets`（`PaintCheckbox`），替换 `TextToolbar` 里系统 `Checkbox()`（原 16×16 无边框，与原版差距大）。样式按 `UI_Dump\复选框.txt`+`文字编辑.txt` 对齐 WinUI 3：方框 20×20 / 圆角 4 / 1px 描边，未选中 `#06000000` 填充 + `#72000000` 描边（hover 转 `#80F9F9F9`），选中 `#0067C0` 填充 + 白色居中对勾（`sys.symbol.checkmark` 18fp，实测 14×9vp 占方框 70%，与 dump 的 14.2×8.3 一致；半选 `sys.symbol.minus`），标签 14fp / 与方框间距 8 / 行高 32，**整行（含文字）可点**切换，支持 disabled。实测：未选中/选中外观与 dump 一致，勾居中（方框内上下左右余量各 11~6px 对称），点方框与点「背景填充」文字均能切换并触发预览刷新（shots/cb08_zoom、cb09_zoom、cb_compare）。

2026-12-07 绘图区滚动条：新增 `view/widgets/CanvasScrollBar.ets`（12vp 经典滚动条：两端 12×12 三角箭头、浅灰轨、6vp 灰色圆角滑块，几何/配色对齐 `UI_Dump\滚动条.txt/.png`）；`PaintCanvasArea` 外层 Scroll 改 `Scroller` + `ScrollDirection.FREE`，按内容尺寸与视口**逐方向**条件渲染 V/H 滚动条——某方向内容超出即常驻显示（不自动隐藏），未超出自动隐藏；实测 445% 双向常驻、115% 仅纵向（宽度足够时横向消失）、100% 全部隐藏；拖动滑块与点击轨道翻页有效，画布拖拽绘制无回归（shots/scroll09_high、scroll07_100、scroll34_draw）。

自由绘制平滑（半透明单路径重绘无接缝）、形状拖拽预览、撤销/重做、缩放（状态栏滑条+按钮）、调色板选色（含第三行空槽吸附）、大小/不透明度滑条、分级折叠 6 档全量回归（aa start --ww 固定尺寸验证 L0–L5 全过）、窗口最大化/还原（标题栏按钮走 `maximize()`/`recover()`，图标随 `windowStatusChange` 切换）。
2026-12-05 Phase 1 重构后回归：绘制/形状/填充/取色/撤销重做/6 档折叠全部行为等价（基线对拍 shots/baseline/ vs shots/p1_*）。
2026-12-05 Phase 2 完成：画笔 flyout（9 行=选中指示条+文字+笔触预览，几何对齐原版 MenuFlyout：行高 42、指示条 3×16、预览 96×40、面板 241 宽）+ 9 种笔刷渲染（毛笔/书写笔 45° 定角方头、喷枪颗粒、蜡笔纹理、记号笔方帽、水彩晕染）+ 毛笔主画布绘制验证 + L0/L3 折叠回归。截图 shots/p2_menu24（flyout 全览）、p2_callidraw（毛笔笔迹）、p2_final_L0/L3。
2026-12-05 Phase 3 完成：形状组三下拉 flyout（轮廓 5 行=无轮廓/1px/3px/5px/8px；填充 7 行=无填充/纯色/蜡笔/记号笔/油漆桶/普通画笔/水彩；大小 4 行=1px/3px/5px/8px）+ 形状渲染新语义（outlineWidth 描边宽、fillMode 填充样式用 color2、fillSize 纹理笔触宽；纹理填充=clip 后水平扫描线复用笔刷引擎 textureFill）+ 8px 粗轮廓绘制验证 + 蜡笔纹理填充平板验证通过 + priorityGesture 手势修复（垂直拖拽曾被 Scroll 抢走）。截图 shots/p3_outline_flyout/p3_fill_flyout/p3_size_flyout/p3_rect8px。
2026-12-05 平板回归（MatePad Pro 模拟器）：画笔 flyout 位置 bug 修复（锚点 x 改 ClickEvent、y 改 Ribbon 底缘动态上报，替代硬编码 194）；四 flyout（画笔/轮廓/填充/大小）位置全部紧贴 Ribbon 底缘验证通过；矩形对角拖拽（priorityGesture）+ F5 全撤销清空验证通过。截图 shots/p3_brushfix1/p3_dbg_f1…f4/p3_tab_rect/p3_tab_clear。
2026-12-05 bindPopup 迁移（用户要求，替代自研 flyout）：四个下拉（画笔 9 行/轮廓 5 行/填充 7 行/大小 4 行）全部改系统 bindPopup，平板验证弹出正常、位置紧贴按钮、选中态/预览正确；图标修正——从 PaintIcons.ttf 按码点重提 E666（轮廓）/F42B（填充）/E70D（▼caret）三个字形（tools/extract_glyph.py），修正早期错误字形。截图 shots/p4_bindpopup_brush/p4_v3_outline/p4_v3_fill/p4_glyphs_zoom。教训：点击坐标必须用无障碍树实测（本轮曾因推算坐标偏低 80px 点错按钮，误判"按钮消失"——实际 UI 一直正常）。
2026-12-06 Phase 5 完成：文字工具全链路（工具按钮→Ribbon 下浮出文本格式条 749×48：字体/字号下拉+B I U S+左中右对齐+背景填充，几何对齐原版 dump；点画布开虚线编辑框、框内输入、框外提交+新点开框、Esc/切工具自动提交；提交为 kind='text' 可撤销命令，颜色1 文字/颜色2 背景/不透明度跟随滑条）。用户反馈修复（编辑态与提交态不一致）：编辑中文字改预览层实时渲染（与提交同渲染器，字号/位置/对齐逐像素一致）、TextArea 透明承载输入+px2fp 像素字号+textAlign 跟随光标；对齐/字号/字体/样式/颜色/不透明度全部即时预览。验证：居中对齐编辑中文字立即跳框中央（提交后 [1232..1247] 与编辑态一致）、48px 即时变大（dark 125→868）、提交后 [1224..1256] 居中同锚点。截图 shots/p6_textbar/p6_editbox/p6_typed_zoom/p6_rendered_zoom2/p6_bold48/p6_right2/p6_toolswitch/p6_preview_edit_zoom/p6_preview_center_zoom/p6_preview_48_zoom/p6_preview_48c。
2026-12-06 Phase 4 完成：命令栏三下拉菜单（文件 12 项+4 分隔线=新建 Ctrl+N/打开/导入到画布/最近使用的文件/保存 Ctrl+S/另存为/另存为项目/打印/共享/设置为桌面背景/图像属性 Ctrl+E/退出，几何对齐原版 dump：面板宽 220、行高 33、图标 16、快捷键右对齐；编辑 4 项=剪切/复制/粘贴/复制可见层全灰待 Phase 6；查看 8 项=缩放子菜单（放大/缩小/100%/适应窗口，嵌套 bindPopup 右侧弹出）/标尺/网格线/状态栏（勾选态）/始终显示工具栏/自动隐藏工具栏/全屏 F11/缩略图）+ 真实功能（新建=history.clear() 清空画布、退出=terminateSelf、缩放子菜单接 zoomBy/zoomFit、状态栏 toggle、全屏=隐藏全部 UI+顶部中央"退出全屏"浮动按钮）+ 快捷键（F11 全屏切换/Esc 退全屏已验证；Ctrl+Z/Y/N 代码就绪但 uinput 无法注入修饰键组合，待真机验证）。菜单图标 17 个从 PaintIcons.ttf 按码点提取（tools/extract_menu_glyphs.py：E7C3 新建/E838 打开/E89D 导入/E74E 保存/E792 另存为/E749 打印/E72D 共享/E667 桌面背景/F3F0 图像属性/E8BB 退出/E8C6 剪切/E8C8 复制/E77F 粘贴/F194 复制可见层/E8A3 缩放/E740 全屏/E661 缩略图）。截图 shots/p5_file_zoom/p5_edit_zoom/p5_view2_zoom/p5_zoom_sub_zoom/p5_fullscreen/p5_f11。
2026-12-06 图片打开/导入（Phase 6 前置）：文件菜单「打开」「导入到画布」接系统 DocumentViewPicker（图片后缀过滤、单张）→ ImageKit 异步解码（长边 2560 降采样、失败减半重试、finally 释放）→ ImageCommand 渲染。打开=替换文档（实测 2880×1920 截图→画布 2560×1707、自动 40% 适应视口、标题改为文件名、可继续绘制且 40% 坐标正确、撤销笔画后图片经全量重放保留）；导入=按当前画布预缩放叠加左上角（1024×768 画布实测 1024×683），撤销移除/重做恢复；解码期全窗遮罩 + 串行锁防重复触发；返回键取消选择静默恢复原文档（picker result count=0）。截图 shots/imgrun05（打开）、imgrun06（图上绘制）、imgrun07（撤销笔画后重放）、imgrun08/09/10（导入→撤销→重做）、imgfinal01（最终版打开）、imgbusy。已知简化：打开后的图片作为第一条可撤销命令（再撤销会回到空白画布）；超过 2560 的长边会被降采样。
2026-12-06 图片保存/分享（用户手动验证通过）：保存/另存为=OffscreenCanvas 1:1 导出（密度反向缩放、白底、命令栈重放）→ ImagePacker PNG → DocumentViewPicker.save 写文件；首次弹框、之后保存静默覆盖（实测文件 22KB、时间戳更新），失败自动回退弹框；分享=ShareKit systemShare 面板（cacheDir 临时 PNG + 文件 URI）。入口：命令栏保存/共享图标、文件菜单三行、Ctrl+S / Ctrl+Shift+S。截图 shots/save01（保存框）、save02（保存完成）、save03（覆盖保存无弹框）、save04/05（下载目录已有 无标题.png 22KB）、props01（旧版对话框）。
2026-12-06 图像属性（Ctrl+E）完成：几何对齐 `UI_Dump\图像属性.png`（标题「映像属性」20、文件属性只读三行、单位单选 英寸/厘米/像素、图像大小 宽度/高度+默认、底部等宽 确定/取消）；默认画布改为 **1152×648 / 120 DPI**（`DEFAULT_CANVAS_W/H`，新建与启动生效）；应用尺寸 = 按 DPI 换算像素后改画布（实测 600×648 → 默认按钮 1152×648 恢复、状态栏同步、画布宽度随尺寸变化；切英寸显示 9.6×5.4；取消不改）。截图 shots/props02（最终外观）、props03（尺寸编辑）、props05（恢复默认）。
2026-12-06 单选框修正 + 滑条组件化：单选框按原版改为「实心强调色粗环 + 白色内孔」（此前误做成细环+圆点），抽成 `RadioDot`/`RadioOption` 组件（shots/radio_orig_zoom vs radio_new_zoom、props04b）；状态栏缩放条从系统 Slider 换成自定义 `HSlider`（与左侧 VSlider 同一视觉：白盘+强调点+蓝填充轨），点击/拖拽实测 100%→150%/125%（shots/slider01/slider02）。
2026-12-07 映像属性细节：底部按钮区改为原版 ContentDialog 页脚样式——整条 `#F3F3F3` 背景（新颜色 `paint_dialog_footer_bg`）+ 顶部 1px 分隔线 + 左右 24 / 上下 20 内边距，卡片 `clip(true)` 让页脚跟随底部圆角；实测页脚灰底、确定/取消可用（shots/props06）。
2026-12-07 对话框组件化 + 去遮罩：新增 `DialogFrame`（标题/内容/底栏三插槽，无变暗遮罩，仅透明拦截层），ImagePropsDialog 改为基于它渲染（内容/底栏各自 @Builder）；修复 `@BuilderParam` 直接传 `this.xxx` 导致 this 指错而闪退的问题（改用箭头函数包裹）。实测：打开不再压暗背景、单选框切换 9.6/5.4、取消/确定正常且进程存活（shots/props09）。
2026-12-07 颜色资源整理：从 `UI_Dump/*浅色.txt` 提取官方 Fluent 色值（文本 4 档/控件填充 4 档/描边 3 档/背景 4 档/卡片/图层/smoke/强调），写入 `color.json` 的 `fluent_*` 令牌；`paint_*` 全部改为官方值（文本 #E4000000、hover #09000000、分隔线 #0F000000、输入框 #29000000、滑条轨 #72000000、浮动卡 #B3FFFFFF 等）；TextToolbar/Index/DialogFrame/RadioDot 中的 UI 色字面量全部换成资源引用。实测主界面/文件菜单/映像属性外观正常（shots/theme01/theme02/theme03）。
2026-12-07 退出前保存提示：`paint.modified` 脏标记（history.execute/commitRendered/undo/redo 置 true，clear/打开图片/saveTo 置 false）+ `paint.exitPromptOpen`；文件菜单「退出」与标题栏关闭按钮有未保存修改时弹 `SaveChangesDialog`（复用 `DialogFrame`，**文案对齐 `UI_Dump\保存提示对话框.txt/.png`**：标题「是否要保存?」、内容 `"无标题"中有未保存的更改。`（ASCII 双引号）、底栏三等宽 保存/不保存/取消、卡片宽 320vp）。保存=关闭提示后走 `saveImage`（返回 boolean），成功才 `terminateSelf`，取消保存则留在应用；`saveImage` 改为 `Promise<boolean>`（成功 true，取消/失败 false）。实测：画一笔→文件→退出→提示出现；取消保留应用且再次退出仍提示；不保存立即退出；保存→系统文件框（导航到 下载、同名文件确认替换）→文件写入 18KB、应用退出（shots/exit01..05、exit_prompt）。系统文件对话框导航实测（uinput 双击注入）：文件夹行**必须双击**进入（单击仅选中/无跳转），面包屑单击即可返回上级；保存框默认落在 下载。

## 历史交付明细（Phase 3–5）

### Phase 5 交付（文字工具）

- `engine/tools/TextTool.ets`：`TextTool.onClick`（落点开编辑框：textEditing/textX/textY/textStr）+ `buildEditingItem()`（构造当前编辑态 text 笔画，提交与预览共用保证两态渲染一致）+ `refreshTextPreview()`（编辑中格式变化→ToolSession.preview+Preview.render）+ `commitEditingText()`（提交为 text 命令）。提交触发三处：CanvasArea Stack onClick（框外点击）、Index onKeyEvent（Esc=66）、TextToolbar aboutToDisappear（切工具/进全屏）。
- **编辑态渲染方案（2026-12-06 用户反馈修复）**：编辑中文字由**预览层实时渲染**（与提交共用 buildEditingItem+text 渲染器，字号/位置/对齐逐像素一致）；TextArea 仅承载输入与光标——fontColor 透明、backgroundColor 透明、padding(0)、fontSize/lineHeight 用 `px2fp()` 强制像素字号（免 fp 缩放）、textAlign 跟随对齐（光标同步跳动，枚举 Start/Center/End）。刷新触发点：TextArea onChange、TextToolbar 全部格式按钮（字体/字号/B I U S/对齐/背景填充）、ColorsGroup 调色板 ROW1/ROW2、不透明度 VSlider。
- `paint` 新增 @Trace：textEditing/textX/textY/textStr/fontFamily('HarmonyOS Sans SC')/fontSize(24)/bold/italic/underline/strikethrough/textAlign('left')/textBgFill/ribbonBottom；常量 `TEXT_BOX_W`(240)/`FONT_SIZES`(16 档 8..72)/`FONT_FAMILIES`(5 项)。
- `StrokeItem` 新增：fontFamily/bold/italic/underline/strikethrough/align/bgFill/bgColor/boxW。
- `RendererRegistry` text 渲染器重写：font 拼串（bold/italic）、行宽 measureText、对齐 `textLineX()`（static 方法，坑 22）、背景逐行 fillRect(boxW 宽)、下划线/删除线手绘横线（lineWidth=max(1, fontSize/14)）。
- `view/TextToolbar.ets`：格式条浮层（几何对齐原版 dump 749×48：字体 190×32/字号 72×32 bindPopup 下拉、B I U S 32×32 图标按钮（PaintIcons 字形转 SVG）、对齐 32×32（同上字形）、背景填充 Checkbox+文字 120×32、VDivider 分隔）；挂 Index 根 Stack position(ribbonBottom+8) 居中。
- `PaintRibbon` onAreaChange 上报 `paint.ribbonBottom`（globalPosition.y+height）。
- `PaintCanvasArea`：编辑框 TextArea（虚线边框 ACCENT、字号/字体/粗斜体实时跟随、lineHeight=fontSize*1.25 对齐渲染器、key=锚点强制重建、onChange→textStr）；Stack onClick 前置 `insideEditBox()` 判断（框内点击交给 TextArea 定位光标，框外提交+新落点开框）。
- Index：TextToolbar 浮层（tool===Text && !fullscreen）+ Esc 提交分支。
- 已验证：格式条渲染/编辑框出现/框内输入/框外提交+新框/字号 48+粗体（像素对比 2.1× 高度 6.7× 暗像素）/右对齐（文字右缘 1171≈框右缘 1180）/撤销重做（25→0→25 暗像素）/Esc 关框/切工具自动提交（253 暗像素）。截图 shots/p6_textbar/p6_editbox/p6_typed_zoom/p6_rendered_zoom2/p6_bold48/p6_right2/p6_toolswitch。背景填充色块未做视觉验证（color2=白在白画布不可见），fillRect 逻辑与形状填充同路径。
- 已知简化（vs 原版）：编辑框不可拖动/拉宽/旋转，多行对齐以固定 TEXT_BOX_W=240 为基准；编辑框内无下划线/删除线装饰预览（TextArea 不支持 decoration）。

### Phase 4 交付（命令栏菜单）

- `view/menubar/MenuRows.ets`：MenuRow（图标 16+文字+快捷键右对齐+子菜单箭头 sys.symbol.chevron_right+disabled 灰）/MenuCheckRow（勾选 sys.symbol.checkmark）/MenuSep；行高 33、面板宽 220（对齐原版 dump 220×408）。
- `view/menubar/CommandMenus.ets`：FileMenuContent（12 项+4 分隔线；新建=history.clear()、退出=terminateSelf，其余 disabled）/EditMenuContent（4 项全灰待 Phase 6）/ViewMenuContent（ZoomRow 嵌套 bindPopup 右弹子菜单=放大/缩小/100%/适应窗口；状态栏 toggle；全屏开关）+ZoomSubContent。
- `PaintCommandBar`：三 TextMenuButton 各挂 bindPopup（**builder 必须 @Builder 方法**，坑 18）；toggle 互斥。
- `paint.showStatusBar/fullscreen/viewportW/viewportH`（@Trace）+ `zoomBy(delta)`（步进吸附 5）/`zoomFit()`（min 视口比，floor 到 5，clamp 10..1000）；CanvasArea Scroll onAreaChange 上报视口。
- `CommandHistory.clear()`：清空双栈+needsReplay（新建文档用）。
- Index：全屏分支（if !paint.fullscreen 渲染四条 UI）+顶部中央"退出全屏"浮动按钮+onKeyEvent 快捷键（F11=2094 全屏切换、Esc=66 退全屏、Ctrl+Z/Y/N 经 getModifierKeyState——uinput 无法注入修饰键，待真机验证）。

### Phase 3 交付（形状组）

- `paint.shapeOutlineWidth`(3)/`shapeFillMode`('none')/`shapeFillSize`(3)（@Trace）；常量 `SHAPE_OUTLINE_WIDTHS`/`SHAPE_FILL_ITEMS`/`SHAPE_FILL_SIZES`。
- `StrokeItem.outlineWidth/fillColor/fillSize`；ShapeTool 读三字段（形状描边宽不再用 brushSize 滑条）。
- `RendererRegistry` shape 渲染器：closed 形状才填充；solid/oilbrush=纯色 fill；crayon/marker/brush/watercolor=textureFill（clip+水平扫描线，step=max(1.5, fillSize*0.7)，每线构造 brush StrokeItem 复用笔刷引擎）。
- `view/widgets/LinePreview.ets`（线宽预览，0=斜杠）/`FillPreview.ets`（填充效果预览，纹理复用 textureFill）。
- `ShapesGroup` 三按钮 onTap 经 ClickEvent.target.area.globalPosition.x 读锚点（Common.ets 三按钮 onTap 签名升级为 `(e: ClickEvent) => void`，无参写法兼容）；行组件 OutlineFlyoutRow/FillFlyoutRow/SizeFlyoutRow（注意 size 属性名冲突→strokeSize）。
2026-12-19 重设大小和倾斜对话框按 UI_Dump\重设大小和倾斜.txt/.png 重排（用户要求对齐原版）：卡片宽改为 320（内容区 270 + 左右 25 内边距）；「重设大小」「倾斜」为 Normal 字重 19 高分组标题；单选「百分比」「像素」由上下堆叠改为**并排**（各 120×32、圆点 20×20）；尺寸两列 115 宽（标签 19 + 框 33），中间加 28×28 锁定按钮（选中=强调色填充+白色链环，对应原版 MaintainAspectRatioButton），取代原来的「保持纵横比」复选框；倾斜两列 131 宽、列间距 8；尺寸框与角度框都加了 %/px、° 后缀。实现上把单选项与带后缀输入框抽为 @ComponentV2 子组件（ResizeRadio/UnitTextBox）：实测带参 @Builder 在 V2 下参数不随状态重算，会出现「后缀已切换、圆点与数值未变」的错位。平板实测：百分比 100% ↔ 像素 359×308 双向换算正常；锁定关闭时改宽 50 高度保持 100、锁定开启时改宽 80 高度同步 80；设 80% + 水平倾斜 20° 点确定后对话框关闭、画布变为 376×246。
2026-12-19 重设大小和倾斜对话框：倾斜角度输入按原版 NumberBox 语义实现，锁定按钮改用字体图标（用户反馈）。① 链环图标不再自绘：新增 tools/extract_link.py 按码点从 PaintIcons.ttf 提取字形（U+E71B → paint_aspect_ratio.svg，viewBox 2048、y 翻转），选中态用 fillColor 白色着色、未选中正文色。② 尺寸框去掉 %/px 后缀（原版只有倾斜列在框内显示单位）。③ 角度输入改为「父级持数值、子组件只负责显示与输入」：未编辑显示 `N°`、聚焦显示裸数字便于编辑、失焦时纯数字且在 -89..89 则提交并补 °、其他无效内容静默回退到上一个有效值、用户手动清空则保持空值 + 红色边框并禁用「确定」。④ PaintTextBox 增加 invalid（整框红描边，聚焦时底边 2px）与 onFocusChange 两个参数——自定义组件外部挂的 .onFocus/.onBlur 不生效，必须内部转发；新增颜色 paint_input_error_border #C42B1C（WinUI Critical）。平板实测：初始 0°/0°、聚焦显示裸数字、失焦补 °（20°）、非法内容 0abc 失焦回退 0°、清空后保持空 + 红框。
