"""从 PaintIcons.ttf 按码点提取字形转 SVG（16x16 em 网格，y 翻转）"""
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen

FONT = r'D:\DEV\homo\paint\Assets\PaintIcons.ttf'
font = TTFont(FONT)
glyphset = font.getGlyphSet()
cmap = font.getBestCmap()
upm = font['head'].unitsPerEm
print('unitsPerEm =', upm)


def glyph_to_svg(cp, out_path):
    name = cmap[cp]
    pen = SVGPathPen(glyphset)
    glyphset[name].draw(pen)
    d = pen.getCommands()
    svg = ('<svg viewBox="0 0 %d %d" xmlns="http://www.w3.org/2000/svg">\n'
           '<path d="%s" transform="translate(0,%d) scale(1,-1)" fill="black"/>\n'
           '</svg>\n') % (upm, upm, d, upm)
    with open(out_path, 'w', encoding='utf-8') as f:
        f.write(svg)
    print(out_path, 'written, path len =', len(d))


glyph_to_svg(0xE666, r'D:\DEV\homo\paint\entry\src\main\resources\base\media\paint_outline.svg')
glyph_to_svg(0xF42B, r'D:\DEV\homo\paint\entry\src\main\resources\base\media\paint_fillmode.svg')
glyph_to_svg(0xE70D, r'D:\DEV\homo\paint\entry\src\main\resources\base\media\paint_caret.svg')
# 状态栏「适应窗口大小」：E45E=括号+空心圆（默认），E45D=实心圆（激活时叠在 E45E 上）
glyph_to_svg(0xE45E, r'D:\DEV\homo\paint\entry\src\main\resources\base\media\paint_fit_view.svg')
glyph_to_svg(0xE45D, r'D:\DEV\homo\paint\entry\src\main\resources\base\media\paint_fit_view_on.svg')
# 旋转菜单（原版 旋转菜单.png / UI_Dump）：向右 90 / 向左 90 / 180 / 自定义（中性色字形，区别于功能区蓝色 RotateRight.svg）
glyph_to_svg(0xE662, r'D:\DEV\homo\paint\entry\src\main\resources\base\media\paint_menu_rotate_right.svg')
glyph_to_svg(0xE663, r'D:\DEV\homo\paint\entry\src\main\resources\base\media\paint_menu_rotate_left.svg')
glyph_to_svg(0xE664, r'D:\DEV\homo\paint\entry\src\main\resources\base\media\paint_menu_rotate_180.svg')
glyph_to_svg(0xE7AD, r'D:\DEV\homo\paint\entry\src\main\resources\base\media\paint_menu_rotate_custom.svg')
