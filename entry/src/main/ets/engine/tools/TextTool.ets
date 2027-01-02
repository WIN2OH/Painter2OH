/**
 * 文字工具：单击画布使用默认文字框，拖拽画布则像拉选区一样先框出文字区；
 * 提交把编辑文本固化为可撤销 text 命令
 * 提交时机（commitEditingText）：点击编辑框外 / Esc / 切走文字工具（TextToolbar 卸载）
 * 编辑中文字由预览层实时渲染（refreshTextPreview，与提交渲染器同一路径，
 * 保证编辑态与提交态字号/位置/对齐逐像素一致——TextArea 仅承载输入与光标）。
 */
import { TEXT_BOX_MIN_W, TEXT_BOX_MIN_H } from '../../model/TextDefaults';
import { paint } from '../../model/PaintModel';
import { StrokeItem } from '../../model/StrokeItem';
import { ToolEvent, ToolHandler } from './ToolRegistry';
import { StrokeCommand } from '../commands/StrokeCommands';
import { history, RenderContext, ToolSession } from '../PaintCommand';
import { Preview } from '../render/Preview';
import { screenDensity } from '../render/DocumentBitmap';

export class TextTool extends ToolHandler {
  private downX: number = 0;
  private downY: number = 0;

  isClickType(): boolean {
    return true;
  }

  /** 拖拽：像拉选区一样先确定文字区范围；松手后再进入文字编辑。 */
  onDown(ev: ToolEvent): void {
    if (paint.textEditing) {
      commitEditingText();
    }
    this.downX = ev.x;
    this.downY = ev.y;
    paint.textDrafting = true;
    paint.textEditing = false;
    paint.textRotation = 0;
    paint.textStr = '';
    paint.textX = this.downX;
    paint.textY = this.downY;
    paint.textBoxW = 0;
    paint.textBoxH = 0;
    paint.textBoxMinH = 0;
  }

  onMove(ev: ToolEvent): void {
    if (!paint.textDrafting) {
      return;
    }
    const x = Math.min(this.downX, ev.x);
    const y = Math.min(this.downY, ev.y);
    const right = Math.max(this.downX, ev.x);
    const bottom = Math.max(this.downY, ev.y);
    paint.textX = x;
    paint.textY = y;
    paint.textBoxW = Math.max(0, right - x);
    paint.textBoxH = Math.max(0, bottom - y);
  }

  onUp(ev: ToolEvent): void {
    if (!paint.textDrafting) {
      return;
    }
    paint.textDrafting = false;
    const w = paint.textBoxW;
    const h = paint.textBoxH;
    if (w < 8 || h < 8) {
      // 拖动距离太短视为单击，保留原来的默认文字框创建方式。
      paint.textX = this.downX;
      paint.textY = this.downY;
      paint.resetTextBox();
    } else {
      paint.textBoxMinH = h;
      paint.textBoxH = h;
    }
    paint.textEditing = true;
    refreshTextPreview();
  }

  /** 单击落点 = 编辑框左上角（原版：点画布出现文本框）；右键文字用另一个颜色 */
  onClick(ev: ToolEvent): void {
    paint.textDrafting = false;
    paint.textX = ev.x;
    paint.textY = ev.y;
    paint.resetTextBox();
    paint.textStr = '';
    paint.textSecondary = ev.secondary;
    paint.textEditing = true;
    refreshTextPreview();
  }
}

/** 仅改变文字框的排版范围，不缩放字形，也不触发位图选区操作。 */
export class TextBoxDrag {
  private start: ToolEvent = new ToolEvent(0, 0);
  private x: number = 0;
  private y: number = 0;
  private w: number = 0;
  private h: number = 0;
  private col: number = 0;
  private row: number = 0;
  private rotating: boolean = false;
  private cx: number = 0;
  private cy: number = 0;
  private startAngle: number = 0;
  private baseRotation: number = 0;

  /** 绕文字框中心旋转一个本地坐标点（屏幕方向，逆时针角为负）。 */
  private rotatedPoint(px: number, py: number, cx: number, cy: number, deg: number): number[] {
    const r = deg * Math.PI / 180;
    const dx = px - cx;
    const dy = py - cy;
    return [cx + dx * Math.cos(r) - dy * Math.sin(r),
      cy + dx * Math.sin(r) + dy * Math.cos(r)];
  }

  begin(ev: ToolEvent): boolean {
    this.rotating = false;
    this.start = ev;
    this.x = paint.textX;
    this.y = paint.textY;
    this.w = paint.textBoxW;
    this.h = paint.textBoxH;
    const radius = 10 * 100 / paint.viewport.zoom;
    const cx = this.x + this.w / 2;
    const cy = this.y + this.h / 2;
    // 旋转柄在覆盖层本地坐标 (w/2, -17vp)，随文字框旋转。
    const rp = this.rotatedPoint(cx, this.y - 17 * 100 / paint.viewport.zoom, cx, cy, paint.textRotation);
    if (Math.hypot(ev.x - rp[0], ev.y - rp[1]) <= Math.max(radius, 14 * 100 / paint.viewport.zoom)) {
      this.rotating = true;
      this.cx = cx;
      this.cy = cy;
      this.startAngle = Math.atan2(ev.y - cy, ev.x - cx);
      this.baseRotation = paint.textRotation;
      return true;
    }
    // 旋转后的文字框只接受旋转柄，避免轴对齐控制柄在旋转坐标系里误缩放。
    if (paint.textRotation !== 0) {
      return false;
    }
    this.col = Math.max(0, Math.min(2, Math.round((ev.x - this.x) * 2 / this.w)));
    this.row = Math.max(0, Math.min(2, Math.round((ev.y - this.y) * 2 / this.h)));
    return (this.col !== 1 || this.row !== 1) &&
      Math.hypot(ev.x - this.x - this.col * this.w / 2, ev.y - this.y - this.row * this.h / 2) <= radius;
  }

  update(ev: ToolEvent): void {
    if (this.rotating) {
      const a = Math.atan2(ev.y - this.cy, ev.x - this.cx);
      let deg = this.baseRotation + (a - this.startAngle) * 180 / Math.PI;
      deg = ((deg % 360) + 360) % 360;
      if (deg > 180) {
        deg -= 360;
      }
      paint.textRotation = Math.round(deg * 10) / 10;
      refreshTextPreview();
      return;
    }
    const dx = Math.round(ev.x - this.start.x);
    const dy = Math.round(ev.y - this.start.y);
    const minW = Math.min(paint.document.canvasW, TEXT_BOX_MIN_W);
    const minH = Math.max(TEXT_BOX_MIN_H, paint.fontSize * 1.25 + 12);
    const right = this.x + this.w;
    const bottom = this.y + this.h;
    if (this.col === 0) {
      paint.textX = Math.min(right - minW, this.x + dx);
      paint.textBoxW = right - paint.textX;
    } else if (this.col === 2) {
      paint.textBoxW = Math.max(minW, this.w + dx);
    }
    if (this.row === 0) {
      paint.textY = Math.min(bottom - minH, this.y + dy);
      paint.textBoxMinH = bottom - paint.textY;
    } else if (this.row === 2) {
      paint.textBoxMinH = Math.max(minH, this.h + dy);
    }
    refreshTextPreview();
  }
}

/** 只对渲染副本折行，保留输入原文和手动换行，拉宽后可重新排版。 */
function layoutText(s: StrokeItem): string {
  const ctx = RenderContext.instance.ctx;
  if (ctx === null || s.text.length === 0) {
    return s.text;
  }
  const lines: string[] = [];
  ctx.save();
  try {
    const style = (s.bold ? 'bold ' : '') + (s.italic ? 'italic ' : '');
    ctx.font = `${style}${s.fontSize * screenDensity()}px ${s.fontFamily}`;
    for (const paragraph of s.text.split('\n')) {
      let line = '';
      for (const ch of paragraph) {
        if (line.length > 0 && ctx.measureText(line + ch).width > s.boxW) {
          lines.push(line);
          line = '';
        }
        line += ch;
      }
      lines.push(line);
    }
  } finally {
    ctx.restore();
  }
  return lines.join('\n');
}

/** 构造当前编辑状态的 text 笔画（提交与预览共用，保证两态渲染一致） */
function buildEditingItem(): StrokeItem {
  const s = new StrokeItem();
  s.kind = 'text';
  // 左键文字用活动颜色 / 右键用另一个颜色；背景恒用互补的副色
  s.color = paint.primaryColor(paint.textSecondary);
  s.alpha = paint.opacity / 100;
  s.x0 = paint.textX;
  s.y0 = paint.textY;
  s.text = paint.textStr;
  s.fontSize = paint.fontSize;
  s.fontFamily = paint.fontFamily;
  s.bold = paint.bold;
  s.italic = paint.italic;
  s.underline = paint.underline;
  s.strikethrough = paint.strikethrough;
  s.align = paint.textAlign;
  s.bgFill = paint.textBgFill;
  s.bgColor = paint.secondaryColor(paint.textSecondary);
  s.boxW = paint.textBoxW;
  s.boxH = paint.textBoxH;
  s.rotation = paint.textRotation;
  s.text = layoutText(s);
  return s;
}

/** 编辑中格式变化（文字/字号/字体/样式/对齐/背景/颜色）后刷新预览层 */
export function refreshTextPreview(): void {
  if (!paint.textEditing) {
    return;
  }
  const item = buildEditingItem();
  paint.textBoxH = Math.max(TEXT_BOX_MIN_H, paint.textBoxMinH,
    item.text.split('\n').length * item.fontSize * 1.25 + 12);
  item.boxH = paint.textBoxH;
  ToolSession.preview = item;
  Preview.render();
}

/** 提交编辑中的文字（空白直接丢弃）；颜色1 文字 / 颜色2 背景 / 不透明度跟随滑条 */
export function commitEditingText(): void {
  if (!paint.textEditing) {
    return;
  }
  const s = buildEditingItem();
  paint.textEditing = false;
  paint.textStr = '';
  Preview.clear();
  if (s.text.trim() === '') {
    return;
  }
  history.execute(new StrokeCommand(s));
}
