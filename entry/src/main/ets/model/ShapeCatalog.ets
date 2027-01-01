import { PaintShape } from './PaintTypes';

/** 形状网格（7 列，与 Win11 画图一致） */
export class ShapeItem {
  shape: PaintShape;
  icon: Resource;

  constructor(shape: PaintShape, icon: Resource) {
    this.shape = shape;
    this.icon = icon;
  }
}

export const SHAPE_ROWS: ShapeItem[][] = [
  [
    new ShapeItem(PaintShape.Line, $r('app.media.paint_line_tool')),
    new ShapeItem(PaintShape.Curve, $r('app.media.paint_curve_tool')),
    new ShapeItem(PaintShape.Oval, $r('app.media.paint_oval_tool')),
    new ShapeItem(PaintShape.Rect, $r('app.media.paint_rectangle_tool')),
    new ShapeItem(PaintShape.RRect, $r('app.media.paint_rounded_rect_tool')),
    new ShapeItem(PaintShape.Polygon, $r('app.media.paint_polygon_tool')),
    new ShapeItem(PaintShape.Triangle, $r('app.media.paint_triangle_tool'))
  ],
  [
    new ShapeItem(PaintShape.RTriangle, $r('app.media.paint_right_triangle_tool')),
    new ShapeItem(PaintShape.Diamond, $r('app.media.paint_diamond_tool')),
    new ShapeItem(PaintShape.Pentagon, $r('app.media.paint_pentagon_tool')),
    new ShapeItem(PaintShape.Hexagon, $r('app.media.paint_hexagon_tool')),
    new ShapeItem(PaintShape.ArrowR, $r('app.media.paint_right_arrow_tool')),
    new ShapeItem(PaintShape.ArrowL, $r('app.media.paint_left_arrow_tool')),
    new ShapeItem(PaintShape.ArrowU, $r('app.media.paint_up_arrow_tool'))
  ],
  [
    new ShapeItem(PaintShape.ArrowD, $r('app.media.paint_down_arrow_tool')),
    new ShapeItem(PaintShape.Star4, $r('app.media.paint_four_point_star_tool')),
    new ShapeItem(PaintShape.Star5, $r('app.media.paint_five_point_star_tool')),
    new ShapeItem(PaintShape.Star6, $r('app.media.paint_six_point_star_tool')),
    new ShapeItem(PaintShape.CalloutRRect, $r('app.media.paint_rounded_rect_callout_tool')),
    new ShapeItem(PaintShape.CalloutOval, $r('app.media.paint_oval_callout_tool')),
    new ShapeItem(PaintShape.Cloud, $r('app.media.paint_cloud_callout_tool'))
  ],
  [
    new ShapeItem(PaintShape.Heart, $r('app.media.paint_heart_tool')),
    new ShapeItem(PaintShape.Lightning, $r('app.media.paint_lightning_tool'))
  ]
];

export const SHAPE_OUTLINE_WIDTHS: number[] = [1, 3, 5, 8];
