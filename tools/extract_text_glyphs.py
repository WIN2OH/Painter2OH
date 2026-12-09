"""从 PaintIcons.ttf 提取文本格式条图标（粗体/斜体/下划线/删除线/三种对齐）为 SVG。
码点取自 UI_Dump\文字编辑.txt 的 PaintUI.PaintFontIcon.Glyph（16×16 图标），
viewBox 用完整 2048 em 方格，保证按 16×16 显示时与原版字形内外边距一致。"""
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen

FONT = r'D:\DEV\homo\paint\Assets\PaintIcons.ttf'
OUT = r'D:\DEV\homo\paint\entry\src\main\resources\base\media'
font = TTFont(FONT)
glyphset = font.getGlyphSet()
cmap = font.getBestCmap()
upm = font['head'].unitsPerEm

GLYPHS = [
    (0xE8DD, 'paint_text_bold.svg'),        # 加粗
    (0xE8DB, 'paint_text_italic.svg'),      # 斜体
    (0xE8DC, 'paint_text_underline.svg'),   # 下划线
    (0xEDE0, 'paint_text_strike.svg'),      # 删除线
    (0xE8E4, 'paint_text_align_left.svg'),  # 左对齐
    (0xE8E3, 'paint_text_align_center.svg'),# 居中对齐
    (0xE8E2, 'paint_text_align_right.svg'), # 右对齐
]

for cp, name in GLYPHS:
    pen = SVGPathPen(glyphset)
    glyphset[cmap[cp]].draw(pen)
    d = pen.getCommands()
    svg = ('<svg viewBox="0 0 %d %d" xmlns="http://www.w3.org/2000/svg">\n'
           '<path d="%s" transform="translate(0,%d) scale(1,-1)" fill="black"/>\n'
           '</svg>\n') % (upm, upm, d, upm)
    path = OUT + '\\' + name
    with open(path, 'w', encoding='utf-8') as f:
        f.write(svg)
    print(name, 'written, path len =', len(d))