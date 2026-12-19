"""提取 PaintIcons.ttf 的指定码点为 SVG（保持 y 翻转、viewBox=unitsPerEm）"""
import sys
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen

FONT = r'D:\DEV\homo\paint\Assets\PaintIcons.ttf'
MEDIA = r'D:\DEV\homo\paint\entry\src\main\resources\base\media'

font = TTFont(FONT)
glyphset = font.getGlyphSet()
cmap = font.getBestCmap()
upm = font['head'].unitsPerEm
print('unitsPerEm =', upm)


def glyph_to_svg(cp, out_path):
    if cp not in cmap:
        print('MISSING codepoint', hex(cp))
        return False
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
    return True


# 命令：python extract_link.py 0xE71B paint_aspect_ratio
cp = int(sys.argv[1], 0)
name = sys.argv[2]
ok = glyph_to_svg(cp, MEDIA + '\\' + name + '.svg')
sys.exit(0 if ok else 1)
