/**
 * 标尺渲染（查看菜单「标尺」开关）：20vp 刻度条，几何对齐原版 dump
 * （UI_Dump\横向标尺.txt / 纵向标尺.txt / 标尺左上角.txt）：
 * - 背景 #F3F3F3，内缘 1px 分隔线 #5F5F5F（横向=底部、纵向=右侧）
 * - 小刻度每 10 文档像素（屏距 = 10×zoom，过密自动放大步长），自内缘起长 6
 * - 主刻度每 100 文档像素（随小步长自适应放大），通高 19，带数值标注
  *   （11px #5F5F5F，含负值；横向=刻度右侧垂直居中；纵向=旋转 -90° 竖排——
  *   自下而上阅读、字顶朝条外缘，组顶对齐主刻度线下方 2px，对齐原版截图）
 * 刻度相位对齐画布文档原点（origin = 文档 0 在标尺条内的 vp 位置），随滚动/缩放重绘。
 */
export class RulerRenderer {
  static readonly BG: string = '#F3F3F3';
  static readonly LINE: string = '#5F5F5F';

  /** 小刻度文档步长：保证屏幕间距 ≥5vp（原版 100% 时 10vp，dump 80% 时 8px） */
  private static minorStep(z: number): number {
    let step = 10;
    while (step * z < 5 && step < 1000000) {
      step *= 5;
    }
    return step;
  }

  /** 主刻度文档步长：小刻度的 10 倍，保证屏幕间距 ≥26vp 容纳数值 */
  private static majorStep(z: number): number {
    let step = RulerRenderer.minorStep(z) * 10;
    while (step * z < 26 && step < 10000000) {
      step *= 10;
    }
    return step;
  }

  /** 横向标尺：len=条长(vp)，origin=文档 x=0 在条内位置(vp)，z=缩放系数 */
  static drawHorizontal(ctx: CanvasRenderingContext2D, len: number, origin: number, z: number): void {
    RulerRenderer.drawStrip(ctx, len, origin, z, true);
  }

  /** 纵向标尺：origin=文档 y=0 在条内位置(vp) */
  static drawVertical(ctx: CanvasRenderingContext2D, len: number, origin: number, z: number): void {
    RulerRenderer.drawStrip(ctx, len, origin, z, false);
  }

  private static drawStrip(ctx: CanvasRenderingContext2D, len: number,
    origin: number, z: number, horizontal: boolean): void {
    const size = 20;
    if (len <= 0 || z <= 0) {
      return;
    }
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    // 清屏/铺底宽高必须随方向交换：纵向条是 20 宽 × len 高，沿用横向的 (len, 20)
    // 会把清屏与背景都限制在顶部 20vp 条带——其余区域既铺不上底色也清不掉旧内容，
    // 滚动/缩放每次重绘的刻度与标签全部叠加成重影（2027-01-01 纵向标尺重影根因）。
    // 超界余量兜底：@Monitor 重绘先于布局时缓冲还是旧尺寸（超界部分被画布裁剪，无副作用）。
    if (horizontal) {
      ctx.clearRect(0, 0, len + 64, size + 16);
      ctx.fillStyle = RulerRenderer.BG;
      ctx.fillRect(0, 0, len, size);
    } else {
      ctx.clearRect(0, 0, size + 16, len + 64);
      ctx.fillStyle = RulerRenderer.BG;
      ctx.fillRect(0, 0, size, len);
    }
    ctx.fillStyle = RulerRenderer.LINE;
    // 内缘分隔线（dump：横向 y=18.5 / 纵向 x=18.5 的 1px 线）
    if (horizontal) {
      ctx.fillRect(0, size - 2, len, 1);
    } else {
      ctx.fillRect(size - 2, 0, 1, len);
    }
    const minor = RulerRenderer.minorStep(z);
    const major = RulerRenderer.majorStep(z);
    // 可见文档范围（含负值：刻度相位对齐文档原点，向两侧延伸，如 dump 的 -400 标注）
    const dMin = Math.floor((0 - origin) / z / minor) * minor;
    const dMax = (len - origin) / z;
    for (let d = dMin; d <= dMax; d += minor) {
      const p = Math.round(origin + d * z);
      if (p < 0 || p >= len) {
        continue;
      }
      const isMajor = ((d % major) + major) % major === 0;
      if (horizontal) {
        if (isMajor) {
          ctx.fillRect(p, 0, 1, size - 1);
        } else {
          ctx.fillRect(p, size - 7, 1, 6);
        }
      } else {
        if (isMajor) {
          ctx.fillRect(0, p, size - 1, 1);
        } else {
          ctx.fillRect(size - 7, p, 6, 1);
        }
      }
    }
    // 数值标注（后画，覆盖在刻度线之上；颜色与刻度同为 #5F5F5F）。
    // 起点必须对齐到 major 倍数：dMin 只对齐 minor，直接作起点会让标签错相
    // （实测纵向标尺出现 -20/80/180 而非 0/100/200）。
    ctx.font = '11px sans-serif';
    ctx.fillStyle = RulerRenderer.LINE;
    const dLabel0 = Math.ceil(dMin / major) * major;
    if (horizontal) {
      ctx.textAlign = 'left';
      ctx.textBaseline = 'middle';
      for (let d = dLabel0; d <= dMax; d += major) {
        const p = Math.round(origin + d * z);
        const label = `${d}`;
        if (p < -2 || p + 1 + label.length * 6.5 > len) {
          continue;
        }
        ctx.fillText(label, p + 1, 7);
      }
    } else {
      // 原版纵向标尺数字为旋转 -90° 的竖排文字：自下而上阅读、字顶朝条外缘（左），
      // 组顶对齐主刻度线下方 2px（对齐原版截图，2027-01-01）。
      ctx.textAlign = 'left';
      ctx.textBaseline = 'top';
      for (let d = dLabel0; d <= dMax; d += major) {
        const p = Math.round(origin + d * z);
        const label = `${d}`;
        const tw = ctx.measureText(label).width;
        if (p < 0 || p + 2 + tw > len) {
          continue;
        }
        ctx.save();
        ctx.translate(1, p + 2 + tw);
        ctx.rotate(-Math.PI / 2);
        ctx.fillText(label, 0, 0);
        ctx.restore();
      }
    }
  }
}
