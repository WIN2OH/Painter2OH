import { BrushKind } from './PaintTypes';

/** 画笔样式下拉项（顺序对齐原版 flyout：画笔/毛笔/书写笔/喷枪/油画笔/蜡笔/记号笔/普通铅笔/水彩画笔） */
export class BrushItem {
  kind: BrushKind;
  icon: Resource;
  label: string;

  constructor(kind: BrushKind, icon: Resource, label: string) {
    this.kind = kind;
    this.icon = icon;
    this.label = label;
  }
}

export const BRUSH_ITEMS: BrushItem[] = [
  new BrushItem(BrushKind.Round, $r('app.media.paint_brush_icon'), '画笔'),
  new BrushItem(BrushKind.CalligraphyBrush, $r('app.media.paint_calligraphy_brush_icon'), '毛笔'),
  new BrushItem(BrushKind.CalligraphyPen, $r('app.media.paint_calligraphy_pen_icon'), '书写笔'),
  new BrushItem(BrushKind.Airbrush, $r('app.media.paint_air_brush_icon'), '喷枪'),
  new BrushItem(BrushKind.Oil, $r('app.media.paint_oil_brush_icon'), '油画笔'),
  new BrushItem(BrushKind.Crayon, $r('app.media.paint_crayon_icon'), '蜡笔'),
  new BrushItem(BrushKind.Marker, $r('app.media.paint_marker_icon'), '记号笔'),
  new BrushItem(BrushKind.NaturalPencil, $r('app.media.paint_natural_pencil_icon'), '普通铅笔'),
  new BrushItem(BrushKind.Watercolor, $r('app.media.paint_water_color_icon'), '水彩画笔')
];
