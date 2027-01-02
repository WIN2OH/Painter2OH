/** 画布像素尺寸的只读接口：选区/视口模型按需读取，不依赖全局 paint。 */
export interface CanvasBounds {
  readonly canvasW: number;
  readonly canvasH: number;
}
