"""批量提取命令栏菜单所需字形（文件/编辑/查看菜单）"""
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen

FONT = r'D:\DEV\homo\paint\Assets\PaintIcons.ttf'
OUT = r'D:\DEV\homo\paint\entry\src\main\resources\base\media'
font = TTFont(FONT)
glyphset = font.getGlyphSet()
cmap = font.getBestCmap()
upm = font['head'].unitsPerEm

# 码点 -> 输出名（None = 仅验证码点存在）
JOBS = [
    (0xE7C3, 'paint_new.svg'),          # 文件: 新建
    (0xE838, 'paint_open.svg'),        # 文件: 打开
    (0xE89D, 'paint_import.svg'),      # 文件: 导入到画布
    (0xE974, 'paint_submenu_arrow.svg'),  # 子菜单箭头 >
    (0xE74E, 'paint_save.svg'),        # 文件: 保存（覆盖验证）
    (0xE792, 'paint_save_as.svg'),     # 文件: 另存为
    (0xE749, 'paint_print.svg'),       # 文件: 打印（覆盖验证）
    (0xE72D, 'paint_share.svg'),       # 文件: 共享（覆盖验证）
    (0xE667, 'paint_desktop_bg.svg'),  # 文件: 设置为桌面背景
    (0xF3F0, 'paint_image_props.svg'),  # 文件: 图像属性
    (0xE8BB, 'paint_exit.svg'),        # 文件: 退出
    (0xE8C6, 'paint_cut.svg'),         # 编辑: 剪切
    (0xE8C8, 'paint_copy.svg'),        # 编辑: 复制
    (0xE77F, 'paint_paste.svg'),       # 编辑: 粘贴
    (0xF194, 'paint_copy_visible.svg'),  # 编辑: 复制可见层
    (0xE8A3, 'paint_zoom.svg'),        # 查看: 缩放
    (0xE740, 'paint_fullscreen.svg'),  # 查看: 全屏
    (0xE661, 'paint_thumbnail.svg'),   # 查看: 缩略图
]

for cp, name in JOBS:
    if cp not in cmap:
        print('MISSING U+%04X (%s)' % (cp, name))
        continue
    gname = cmap[cp]
    pen = SVGPathPen(glyphset)
    glyphset[gname].draw(pen)
    d = pen.getCommands()
    if name:
        svg = ('<svg viewBox="0 0 %d %d" xmlns="http://www.w3.org/2000/svg">\n'
               '<path d="%s" transform="translate(0,%d) scale(1,-1)" fill="black"/>\n'
               '</svg>\n') % (upm, upm, d, upm)
        with open(OUT + '\\' + name, 'w', encoding='utf-8') as f:
            f.write(svg)
    print('U+%04X -> %s (len %d)' % (cp, name, len(d)))
