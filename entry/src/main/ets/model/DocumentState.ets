/**
 * 文档领域状态：画布像素尺寸、DPI、标题、未保存标记与尺寸持久化。
 * 视口、选区通过 CanvasBounds 实时读取尺寸，不依赖 PaintState 具体实现。
 */
import { Context } from '@kit.AbilityKit';
import { CanvasSizeStore } from '../engine/persist/CanvasSizeStore';
import { DEFAULT_CANVAS_W, DEFAULT_CANVAS_H } from './CanvasDefaults';
import { CanvasBounds } from './CanvasBounds';

@ObservedV2
export class DocumentState implements CanvasBounds {
  @Trace canvasW: number = DEFAULT_CANVAS_W;
  @Trace canvasH: number = DEFAULT_CANVAS_H;
  /** 图像属性：分辨率（DPI，非像素单位换算用） */
  @Trace dpi: number = 120;
  @Trace title: string = '无标题 - 画图';
  /** 文档是否有未保存修改（退出/新建/打开前提示保存） */
  @Trace modified: boolean = false;

  /** 仅更新内存中的像素尺寸（启动恢复等不写持久化的路径）。 */
  setSize(w: number, h: number): void {
    this.canvasW = w;
    this.canvasH = h;
  }

  /** 把当前尺寸写入偏好设置（沿用尺寸的新建等）。 */
  saveSize(context?: Context): void {
    CanvasSizeStore.save(context, this.canvasW, this.canvasH);
  }

  /** 尺寸变更并持久化（打开图片、属性确认、尺寸命令）。 */
  resize(w: number, h: number, context?: Context): void {
    this.setSize(w, h);
    this.saveSize(context);
  }

  /** 新建文档的文档字段复位；像素尺寸沿用当前值，位图与历史由编排层清理。 */
  resetMetadata(): void {
    this.dpi = 120;
    this.title = '无标题 - 画图';
    this.modified = false;
  }
}
