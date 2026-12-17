/**
 * 文档级图像变换命令（裁剪 / 翻转 / 旋转 / 重设大小与倾斜共用）。
 *
 * 位图管线下的做法：变换结果是**烘焙好的一整幅位图**（新尺寸、文档像素 1:1），
 * 命令 apply 时直接把结果贴进文档位图 —— 之前的命令不再需要逐个重放，
 * 因此 replayAll 从「最后一个本类命令」开始重放（见 PaintCanvasArea.replayAll）。
 * revert 恢复旧尺寸并置 needsReplay，历史里的更早命令会按原样重放回来。
 */
import { image } from '@kit.ImageKit';
import { history, PaintCommand } from '../PaintCommand';
import { paint } from '../../model/PaintModel';
import { DocumentBitmap } from '../render/DocumentBitmap';
import { CanvasSizeStore } from '../persist/CanvasSizeStore';

export class DocumentTransformCommand extends PaintCommand {
  /** 变换后的整幅结果（新尺寸、文档像素） */
  private readonly result: image.PixelMap;
  private readonly oldW: number;
  private readonly oldH: number;
  private readonly newW: number;
  private readonly newH: number;

  constructor(result: image.PixelMap, oldW: number, oldH: number, newW: number, newH: number, label: string) {
    super();
    this.result = result;
    this.oldW = oldW;
    this.oldH = oldH;
    this.newW = newW;
    this.newH = newH;
    this.label = label;
  }

  apply(): void {
    paint.canvasW = this.newW;
    paint.canvasH = this.newH;
    paint.clearSelection();
    CanvasSizeStore.save(undefined, this.newW, this.newH);
    // 尺寸变化 → 重建空文档位图，再贴入烘焙结果
    DocumentBitmap.ensure();
    const ctx = DocumentBitmap.ctx;
    if (ctx === null) {
      return;
    }
    const d = DocumentBitmap.density > 0 ? DocumentBitmap.density : 1;
    // 贴图走「vp 原生 1:1」：与 MainCanvas 投递同一路径（文档像素 == 位图物理像素，
    // 目标尺寸按 vp = 像素/d 给出），避免在 1/d 变换下 drawImage 的坐标歧义。
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.clearRect(0, 0, this.newW / d, this.newH / d);
    ctx.drawImage(this.result, 0, 0, this.newW / d, this.newH / d);
    // 恢复文档坐标变换（后续命令按文档像素绘制）
    ctx.setTransform(1 / d, 0, 0, 1 / d, 0, 0);
  }

  /** 重放：直接用烘焙结果重画（跳过更早命令，由 replayAll 的起点控制） */
  replayPixels(): void {
    this.apply();
  }

  revert(): void {
    paint.canvasW = this.oldW;
    paint.canvasH = this.oldH;
    paint.clearSelection();
    CanvasSizeStore.save(undefined, this.oldW, this.oldH);
    history.needsReplay = true;
  }
}
