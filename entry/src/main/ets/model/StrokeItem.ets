/**
 * 笔画/形状/填充/文字 等一切可撤销操作的数据模型（纯数据，无渲染逻辑）
 * kind 取值：
 *   'pencil'  自由绘制（铅笔/画笔/橡皮：按 style 细分渲染）
 *   'fill'    油漆桶填充（种子点 x0/y0）
 *   'shape'   形状拖拽（x0,y0 -> x1,y1 包围盒）
 *   'text'    文字（锚点 x0/y0，文本 text，字号 fontSize）
 */
import { PaintShape, BrushKind } from './PaintModel';

export class StrokeItem {
  kind: string = 'pencil';
  color: string = '#000000';
  /** 线宽（逻辑坐标 px） */
  width: number = 5;
  /** 0-1 */
  alpha: number = 1;
  /** 自由绘制的扁平坐标序列 [x0,y0,x1,y1...] */
  pts: number[] = [];
  /** 形状/填充/文字的渲染细分键 */
  style: string = '';
  /** 笔刷种类（style==='brush' 时有效） */
  brushKind: BrushKind = BrushKind.Round;
  isShape: boolean = false;
  isFill: boolean = false;
  /** 形状填充模式：'none' 无填充 | 'solid' 纯色 | 'crayon' | 'marker' | 'oilbrush' | 'brush' | 'watercolor' 纹理 */
  fillMode: string = 'none';
  /** 形状描边宽（0=无轮廓） */
  outlineWidth: number = 3;
  /** 形状填充色（颜色2） */
  fillColor: string = '#FFFFFF';
  /** 纹理填充笔触宽 */
  fillSize: number = 3;
  shape: PaintShape = PaintShape.Line;
  x0: number = 0;
  y0: number = 0;
  x1: number = 0;
  y1: number = 0;
  /** 文字内容与字号 */
  text: string = '';
  fontSize: number = 24;
  /** 文字格式（原版文本格式条） */
  fontFamily: string = 'HarmonyOS Sans SC';
  bold: boolean = false;
  italic: boolean = false;
  underline: boolean = false;
  strikethrough: boolean = false;
  /** 'left' | 'center' | 'right'（以 boxW 为基准宽） */
  align: string = 'left';
  /** 背景填充（色块用 bgColor，逐行铺 boxW 宽） */
  bgFill: boolean = false;
  bgColor: string = '#FFFFFF';
  /** 文字框宽（对齐基准，逻辑 px） */
  boxW: number = 240;
  /** 文字框高（旋转中心/背景范围，逻辑 px） */
  boxH: number = 0;
  /** 文字旋转角度（度，顺时针；0=水平） */
  rotation: number = 0;
  /** 多边形是否闭合：绘制过程中 false（只描开放折线），双击/切换工具收口后 true。 */
  polygonClosed: boolean = true;
}
