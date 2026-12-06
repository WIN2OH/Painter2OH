"""提取 UI_Dump 菜单 txt 的菜单项结构（Text/快捷键/IsEnabled/几何）。
用法: python tools/dump_menu.py <file.txt> [more.txt ...]
"""
import re
import sys

BLOCK = re.compile(r'^Path: (.+)$', re.M)
CLS = re.compile(r'^Class: (.+)$', re.M)
RECT = re.compile(r'Rectangle: \((\d+),(\d+)\) - \((\d+),(\d+)\)')
PROP = re.compile(r'^- ([A-Za-z.]+): (.*)$', re.M)

WANT = ('MenuFlyoutItem', 'MenuFlyoutSubItem', 'ToggleMenuFlyoutItem',
        'MenuFlyoutSeparator', 'MenuFlyoutPresenter')
KEYS = ('Text', 'KeyboardAcceleratorTextOverride', 'IsEnabled', 'IsChecked',
        'AccessKey', 'Icon', 'Padding', 'Margin', 'CornerRadius', 'Background', 'FontSize')

for path in sys.argv[1:]:
    src = open(path, encoding='utf-8', errors='replace').read()
    starts = [m.start() for m in BLOCK.finditer(src)] + [len(src)]
    print('=' * 18, path, '=' * 18)
    for a, b in zip(starts, starts[1:]):
        blk = src[a:b]
        cm = CLS.search(blk)
        if not cm:
            continue
        cls = cm.group(1).strip().split('.')[-1]
        if cls not in WANT:
            continue
        rm = RECT.search(blk)
        rect = ''
        if rm:
            g = [int(x) for x in rm.groups()]
            rect = 'x=%-4d y=%-4d w=%-4d h=%-3d' % (g[0], g[1], g[2] - g[0], g[3] - g[1])
        props = {m.group(1): m.group(2).strip() for m in PROP.finditer(blk)}
        bits = ['%-22s %s' % (cls, rect)]
        for k in KEYS:
            v = props.get(k)
            if v and v != '(null)' and v not in ('0,0,0,0',):
                bits.append('%s=%s' % (k, v))
        print(' | '.join(bits))
