/**
 * 文字工具：单击画布在落点开编辑框；提交把编辑文本固化为可撤销 text 命令
 * 提交时机（commitEditingText）：点击编辑框外 / Esc / 切走文字工具（TextToolbar 卸载）
 * 编辑中文字由预览层实时渲染（refreshTextPreview，与提交渲染器同一路径，
 * 保证编辑态与提交态字号/位置/对齐逐像素一致——TextArea 仅承载输入与光标）。
 */
import { paint, TEXT_BOX_W } from '../../model/PaintModel';
import { StrokeItem } from '../../model/StrokeItem';
import { ToolEvent, ToolHandler } from './ToolRegistry';
import { StrokeCommand } from '../commands/StrokeCommands';
import { history, ToolSession } from '../PaintCommand';
import { Preview } from '../render/Preview';

export class TextTool extends ToolHandler {
  isClickType(): boolean {
    return true;
  }

  /** 单击落点 = 编辑框左上角（原版：点画布出现文本框）；右键文字用另一个颜色 */
  onClick(ev: ToolEvent): void {
    paint.textX = ev.x;
    paint.textY = ev.y;
    paint.textStr = '';
    paint.textSecondary = ev.secondary;
    paint.textEditing = true;
    refreshTextPreview();
  }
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
  s.boxW = TEXT_BOX_W;
  return s;
}

/** 编辑中格式变化（文字/字号/字体/样式/对齐/背景/颜色）后刷新预览层 */
export function refreshTextPreview(): void {
  if (!paint.textEditing) {
    return;
  }
  ToolSession.preview = buildEditingItem();
  Preview.render();
}

/** 提交编辑中的文字（空白直接丢弃）；颜色1 文字 / 颜色2 背景 / 不透明度跟随滑条 */
export function commitEditingText(): void {
  if (!paint.textEditing) {
    return;
  }
  paint.textEditing = false;
  const str = paint.textStr;
  paint.textStr = '';
  Preview.clear();
  if (str.trim() === '') {
    return;
  }
  const s = buildEditingItem();
  s.text = str;
  history.execute(new StrokeCommand(s));
}
