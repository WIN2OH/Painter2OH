/**
 * 选区操作命令与入口（选择工具菜单用）：
 * - DeleteSelectionCommand：删除选区内容（原位填白，可撤销 → revert 走全量重放）
 * - selectAllPixels：全选（Ctrl+A）
 * - deleteSelectionContent：删除当前选区内容
 * 架构守则：新操作 = 新命令类 implement apply/revert，不改 CommandHistory。
 */
import { history, PaintCommand, RenderContext } from '../PaintCommand';
import { paint, PaintTool } from '../../model/PaintModel';

/** 删除选区内容：光标区填白（画布底色） */
export class DeleteSelectionCommand extends PaintCommand {
  private readonly x: number;
  private readonly y: number;
  private readonly w: number;
  private readonly h: number;

  constructor(x: number, y: number, w: number, h: number) {
    super();
    this.x = x;
    this.y = y;
    this.w = w;
    this.h = h;
    this.label = 'delete-selection';
  }

  apply(): void {
    const rc = RenderContext.instance;
    if (rc.ctx === null) {
      return;
    }
    rc.ctx.fillStyle = '#FFFFFF';
    rc.ctx.fillRect(this.x, this.y, this.w, this.h);
  }

  revert(): void {
    history.needsReplay = true;
  }
}

/** 全选：切到选择工具并覆盖整个画布（Ctrl+A / 菜单「全选」） */
export function selectAllPixels(): void {
  paint.setTool(PaintTool.Select);
  paint.selectionMode = 0;
  paint.setSelectionRect(0, 0, paint.canvasW, paint.canvasH);
}

/** 删除选区内容（历史命令；选区框保留，可继续删除/撤销） */
export function deleteSelectionContent(): void {
  if (!paint.selectionActive || paint.selW <= 0 || paint.selH <= 0) {
    return;
  }
  history.execute(new DeleteSelectionCommand(paint.selX, paint.selY, paint.selW, paint.selH));
}