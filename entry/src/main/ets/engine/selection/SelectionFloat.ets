/**
 * 浮动选区（移动/缩放/旋转选区内容）：把选区内的像素「抬起」，拖动期间由预览层绘制
 * 「原位白色底色 + 目标位置像素图（可含缩放/旋转变换）」，松开时提交为可撤销命令。
 * 仅在拖动期间存在：按下选区内不立即捕获像素，首次移动才 getPixelMap（避免单击也做内存拷贝）。
 * 渲染由 Preview.render 追加调用（本文件不依赖 Preview，避免循环导入）。
 */
import { image } from '@kit.ImageKit';
import { history, PaintCommand, RenderContext } from '../PaintCommand';
import { paint } from '../../model/PaintModel';
import { DocumentBitmap } from '../render/DocumentBitmap';
import { SelectionMask, SelectionSnapshot } from './SelectionMask';

/** 变换选区内容的可撤销命令：原位填白 + 目标位置绘制（平移 + 可选缩放/旋转） */
export class MoveSelectionCommand extends PaintCommand {
  /** 矩形路径用：捕获的选区像素图 */
  private readonly image: image.PixelMap;
  private readonly sx: number;
  private readonly sy: number;
  private readonly sw: number;
  private readonly sh: number;
  private readonly dx: number;
  private readonly dy: number;
  private readonly dw: number;
  private readonly dh: number;
  /** 围绕目标矩形中心的旋转角（弧度） */
  private readonly rot: number;
  /** 提交时的选区几何（自由格式/反向选择按掩码搬运，不能整框搬） */
  private readonly sel: SelectionSnapshot;
  /** 目标选框（撤销恢复原位选框、重做恢复目标选框） */
  private readonly target: SelectionSnapshot;

  constructor(img: image.PixelMap, sx: number, sy: number, sw: number, sh: number,
    dx: number, dy: number, dw: number, dh: number, rot: number, sel: SelectionSnapshot,
    target: SelectionSnapshot) {
    super();
    this.image = img;
    this.sx = sx;
    this.sy = sy;
    this.sw = sw;
    this.sh = sh;
    this.dx = dx;
    this.dy = dy;
    this.dw = dw;
    this.dh = dh;
    this.rot = rot;
    this.sel = sel;
    this.target = target;
    this.label = 'move-selection';
  }

  /**
   * 纯像素搬运（整幅读写）：先把选区像素读到临时缓冲，再把原位置按掩码擦白，
   * 最后按偏移写回目标位置。走 getImageData/putImageData 通道（与油漆桶同源，
   * 实测 drawImage(PixelMap) 在文档位图上是空白，故不使用）。
   */
  apply(): void {
    this.paintPixels();
    // 选框跟随内容：重做回到目标位置（撤销时 revert 会设回原位）
    this.target.restore();
  }

  /** 重放只还原像素，不改选框（否则撤销后选框会被重放改回目标位置） */
  replayPixels(): void {
    this.paintPixels();
  }

  private paintPixels(): void {
    const rc = RenderContext.instance;
    if (rc.ctx === null) {
      return;
    }
    // 简单矩形选区：沿用历史验证可靠的「原位 fillRect 擦白 + drawImage 贴图」路径。
    // （2026-12-17 实测：把擦白换成 getImageData/putImageData 后，紧随其后的 drawImage 不再落地，
    //   目标区变空白；矩形场景无需像素级擦除，直接走旧路径最稳。）
    if (!this.sel.raster && this.sel.path.length < 6) {
      rc.ctx.fillStyle = '#FFFFFF';
      rc.ctx.fillRect(this.sx, this.sy, this.sw, this.sh);
      rc.ctx.save();
      if (this.rot !== 0) {
        const cx = this.dx + this.dw / 2;
        const cy = this.dy + this.dh / 2;
        rc.ctx.translate(cx, cy);
        rc.ctx.rotate(this.rot);
        rc.ctx.translate(-cx, -cy);
      }
      if (this.image !== null) {
        rc.ctx.drawImage(this.image, this.dx, this.dy, this.dw, this.dh);
      }
      rc.ctx.restore();
      return;
    }
    // 自由格式/反向：按掩码取出源像素，再按目标矩形做缩放/旋转变换后写回。
    const d = DocumentBitmap.density > 0 ? DocumentBitmap.density : 1;
    const docW = Math.max(1, Math.round(paint.canvasW));
    const docH = Math.max(1, Math.round(paint.canvasH));
    let img: ImageData;
    try {
      img = rc.ctx.getImageData(0, 0, docW / d, docH / d);
    } catch (e) {
      return;
    }
    const w = img.width;
    const h = img.height;
    const data = img.data;
    const sw = this.sw;
    const sh = this.sh;
    // 纯平移仍走此前验证过的逐像素搬运，避免缩放/旋转的整幅反解影响普通拖动。
    if (this.rot === 0 && this.dw === sw && this.dh === sh) {
      const tmp = new Uint8ClampedArray(sw * sh * 4);
      for (let y = 0; y < sh; y++) {
        for (let x = 0; x < sw; x++) {
          if (!SelectionMask.hit(this.sel, this.sx + x, this.sy + y)) {
            continue;
          }
          const si = ((this.sy + y) * w + (this.sx + x)) * 4;
          const ti = (y * sw + x) * 4;
          tmp[ti] = data[si];
          tmp[ti + 1] = data[si + 1];
          tmp[ti + 2] = data[si + 2];
          tmp[ti + 3] = data[si + 3];
          data[si] = 255;
          data[si + 1] = 255;
          data[si + 2] = 255;
          data[si + 3] = 255;
        }
      }
      for (let y = 0; y < sh; y++) {
        const ty = this.dy + y;
        if (ty < 0 || ty >= h) {
          continue;
        }
        for (let x = 0; x < sw; x++) {
          const tx = this.dx + x;
          if (tx < 0 || tx >= w) {
            continue;
          }
          const ti = (y * sw + x) * 4;
          if (tmp[ti + 3] === 0) {
            continue;
          }
          const di = (ty * w + tx) * 4;
          data[di] = tmp[ti];
          data[di + 1] = tmp[ti + 1];
          data[di + 2] = tmp[ti + 2];
          data[di + 3] = tmp[ti + 3];
        }
      }
      rc.ctx.save();
      try {
        rc.ctx.setTransform(1, 0, 0, 1, 0, 0);
        rc.ctx.putImageData(img, 0, 0);
      } finally {
        rc.ctx.restore();
      }
      return;
    }
    const srcBuf = new Uint8ClampedArray(sw * sh * 4);
    for (let y = 0; y < sh; y++) {
      for (let x = 0; x < sw; x++) {
        if (!SelectionMask.hit(this.sel, this.sx + x, this.sy + y)) {
          continue;
        }
        const si = ((this.sy + y) * w + (this.sx + x)) * 4;
        const ti = (y * sw + x) * 4;
        srcBuf[ti] = data[si];
        srcBuf[ti + 1] = data[si + 1];
        srcBuf[ti + 2] = data[si + 2];
        srcBuf[ti + 3] = data[si + 3];
        data[si] = 255;
        data[si + 1] = 255;
        data[si + 2] = 255;
        data[si + 3] = 255;
      }
    }
    const cos = Math.cos(this.rot);
    const sin = Math.sin(this.rot);
    const cx = this.dx + this.dw / 2;
    const cy = this.dy + this.dh / 2;
    const scaleX = sw / Math.max(1, this.dw);
    const scaleY = sh / Math.max(1, this.dh);
    for (let gy = 0; gy < h; gy++) {
      const v = gy + 0.5 - cy;
      for (let gx = 0; gx < w; gx++) {
        const u = gx + 0.5 - cx;
        // 顺时针正角旋转的逆向采样（与 PixelRotate 同一公式），再映射回源像素网格。
        const lx = Math.round((u * cos + v * sin) * scaleX + sw / 2 - 0.5);
        const ly = Math.round((-u * sin + v * cos) * scaleY + sh / 2 - 0.5);
        if (lx < 0 || ly < 0 || lx >= sw || ly >= sh) {
          continue;
        }
        const ti = (ly * sw + lx) * 4;
        if (srcBuf[ti + 3] === 0) {
          continue;
        }
        const di = (gy * w + gx) * 4;
        data[di] = srcBuf[ti];
        data[di + 1] = srcBuf[ti + 1];
        data[di + 2] = srcBuf[ti + 2];
        data[di + 3] = srcBuf[ti + 3];
      }
    }
    rc.ctx.save();
    try {
      rc.ctx.setTransform(1, 0, 0, 1, 0, 0);
      rc.ctx.putImageData(img, 0, 0);
    } finally {
      rc.ctx.restore();
    }
  }

  revert(): void {
    // 像素回到原位的同时，选框也要回到原位（只重放像素、不动选框会显得「框留在目标处」）
    this.sel.restore();
    history.needsReplay = true;
  }
}

export class SelectionFloat {
  static active: boolean = false;
  static image: image.PixelMap | null = null;
  /** 抬起前的选区（画布像素坐标） */
  static srcX: number = 0;
  static srcY: number = 0;
  static srcW: number = 0;
  static srcH: number = 0;
  /** 相对原位的位移（画布像素） */
  static dx: number = 0;
  static dy: number = 0;
  /** 目标尺寸（缩放后；与 srcW/H 相等 = 未缩放） */
  static dstW: number = 0;
  static dstH: number = 0;
  /** 旋转角（弧度，围绕目标矩形中心） */
  static rot: number = 0;
  /** 正在拖动变换（缩放/旋转期间选区框跟随目标矩形，鼠标不在框内判定范围） */
  static transforming: boolean = false;
  /** 抬起时的选区几何快照（提交命令按此掩码擦除原位） */
  static selSnap: SelectionSnapshot | null = null;
  /** 仅浮动预览使用：原位选中的像素为白色，其余透明。普通矩形无需位图。 */
  private static sourceMask: image.PixelMap | null = null;

  /** 抬起当前选区像素；失败返回 false（此时退化为只移动选框框） */
  static begin(): boolean {
    if (!paint.selectionActive || paint.selW <= 0 || paint.selH <= 0) {
      return false;
    }
    // 已经浮动（上一次拖动还没放下）：沿用最初捕获的像素与原位，避免重复捕获/重复挖洞
    if (SelectionFloat.active) {
      return true;
    }
    const rc = RenderContext.instance;
    if (rc.ctx === null) {
      return false;
    }
    const sx = paint.selX;
    const sy = paint.selY;
    const sw = paint.selW;
    const sh = paint.selH;
    try {
      // 渲染目标是文档位图（OffscreenCanvas，物理像素 = 文档像素×density，vp 尺寸 = w/d）。
      // getPixelMap 用**vp 原生坐标**（忽略 setTransform）：文档坐标 (sx,sy,sw,sh)
      // 必须除以 density 换算成位图 vp 坐标，才能取到对应物理像素区域——
      // 旧代码直传文档坐标导致捕获区域偏移 density 倍（选区内容错位，2026-12-15 用户反馈修复）。
      const d = DocumentBitmap.density;
      const pm = rc.ctx.getPixelMap(sx / d, sy / d, sw / d, sh / d);
      // 画布像素本身是透明底（白色来自组件背景）。默认「不透明选择」= 把选区合成到白底上，
      // 移动时连同白色背景一起搬运（会遮挡下层内容）；开启「透明选择」则保留原始透明像素。
      if (!paint.transparentSelection) {
        SelectionFloat.flattenToWhite(pm);
      }
      // 同一份原位快照同时决定移走哪些像素和原位露白的形状，不随选框移动。
      const source = SelectionSnapshot.capture();
      if (source.path.length >= 6 || source.raster) {
        const mask = SelectionFloat.maskToSelection(pm, source);
        if (mask === null) {
          // 捕获失败时沿用只移动选框的退路，不能把整个矩形当作选中区域。
          pm.release().catch(() => {});
          return false;
        }
        SelectionFloat.sourceMask = mask;
      }
      SelectionFloat.selSnap = source;
      SelectionFloat.image = pm;
      SelectionFloat.srcX = sx;
      SelectionFloat.srcY = sy;
      SelectionFloat.srcW = sw;
      SelectionFloat.srcH = sh;
      SelectionFloat.dx = 0;
      SelectionFloat.dy = 0;
      SelectionFloat.dstW = sw;
      SelectionFloat.dstH = sh;
      SelectionFloat.rot = 0;
      SelectionFloat.active = true;
      return true;
    } catch (e) {
      SelectionFloat.reset();
      return false;
    }
  }

  /** 拖动到目标左上角（画布像素），更新位移 */
  static moveTo(x: number, y: number): void {
    if (!SelectionFloat.active) {
      return;
    }
    SelectionFloat.dx = Math.round(x) - SelectionFloat.srcX;
    SelectionFloat.dy = Math.round(y) - SelectionFloat.srcY;
  }

  /** 缩放到目标尺寸（画布像素；保持左上角跟随选区框） */
  static scaleTo(w: number, h: number): void {
    if (!SelectionFloat.active) {
      return;
    }
    SelectionFloat.dstW = Math.max(1, Math.round(w));
    SelectionFloat.dstH = Math.max(1, Math.round(h));
    // 缩放期间浮块左上角跟随选区框左上角（PaintCanvasArea 同步 paint.selX/Y）
    SelectionFloat.dx = paint.selX - SelectionFloat.srcX;
    SelectionFloat.dy = paint.selY - SelectionFloat.srcY;
  }

  /** 旋转到目标角度（弧度，围绕目标矩形中心） */
  static rotateTo(rot: number): void {
    if (!SelectionFloat.active) {
      return;
    }
    SelectionFloat.rot = rot;
  }

  /**
   * 不透明选择：把 PixelMap 合成到白色背景（alpha 全部置 255）。
   * 画布 getPixelMap 的背景是透明像素，不处理的话移动选区会天然「透明」；
   * 原版默认行为是连同白色背景一起搬运 → 这里按 alpha over white 展平。
   * 仅处理 4 字节/像素格式（RGBA/BGRA），其他格式保持原图。
   */
  private static flattenToWhite(pm: image.PixelMap): void {
    try {
      const info = pm.getImageInfoSync();
      const w = info.size.width;
      const h = info.size.height;
      const rowBytes = pm.getBytesNumberPerRow();
      const total = pm.getPixelBytesNumber();
      if (w <= 0 || h <= 0 || rowBytes <= 0 || total <= 0) {
        return;
      }
      const bpp = Math.round(rowBytes / w);
      if (bpp !== 4) {
        return;
      }
      const buf = new ArrayBuffer(total);
      pm.readPixelsToBufferSync(buf);
      const bytes = new Uint8Array(buf);
      for (let y = 0; y < h; y++) {
        const row = y * rowBytes;
        for (let x = 0; x < w; x++) {
          const i = row + x * 4;
          const a = bytes[i + 3];
          if (a < 255) {
            // 预乘/直通 alpha 两种布局下都等价于 src over white
            const inv = 255 - a;
            bytes[i] = Math.min(255, bytes[i] + inv);
            bytes[i + 1] = Math.min(255, bytes[i + 1] + inv);
            bytes[i + 2] = Math.min(255, bytes[i + 2] + inv);
            bytes[i + 3] = 255;
          }
        }
      }
      pm.writeBufferToPixelsSync(buf);
    } catch (_e) {
      // 读取/写入失败时保留原图（退化为透明搬运）
    }
  }

  /** 预览层绘制：原位白底 + 目标位置像素图（含缩放/旋转变换；ctx 已带缩放变换） */
  static renderPreview(ctx: CanvasRenderer): void {
    if (!SelectionFloat.active || SelectionFloat.image === null) {
      return;
    }
    if (SelectionFloat.selSnap !== null && SelectionFloat.selSnap.path.length < 6
      && !SelectionFloat.selSnap.raster) {
      // 矩形：原位填白 + 目标贴图（历史验证可靠）
      ctx.fillStyle = '#FFFFFF';
      ctx.fillRect(SelectionFloat.srcX, SelectionFloat.srcY, SelectionFloat.srcW, SelectionFloat.srcH);
      if (SelectionFloat.image !== null) {
        ctx.drawImage(SelectionFloat.image,
          SelectionFloat.srcX + SelectionFloat.dx, SelectionFloat.srcY + SelectionFloat.dy,
          SelectionFloat.dstW, SelectionFloat.dstH);
      }
      return;
    }
    if (SelectionFloat.selSnap !== null) {
      SelectionFloat.translateInCanvas(ctx, SelectionFloat.selSnap);
    }
    return;
    ctx.save();
    if (SelectionFloat.rot !== 0) {
      const cx = SelectionFloat.srcX + SelectionFloat.dx + SelectionFloat.dstW / 2;
      const cy = SelectionFloat.srcY + SelectionFloat.dy + SelectionFloat.dstH / 2;
      ctx.translate(cx, cy);
      ctx.rotate(SelectionFloat.rot);
      ctx.translate(-cx, -cy);
    }
    ctx.drawImage(SelectionFloat.image,
      SelectionFloat.srcX + SelectionFloat.dx, SelectionFloat.srcY + SelectionFloat.dy,
      SelectionFloat.dstW, SelectionFloat.dstH);
    ctx.restore();
  }

  /**
   * 把浮动内容画到**屏幕预览层**（普通 Canvas 上下文，drawImage(PixelMap) 已验证可靠）。
   * 离屏文档分辨率预览位图上的 drawImage 实测不落地，所以浮动内容单独走这条通道。
   */
  static renderOnScreen(sc: CanvasRenderingContext2D, zoom: number): void {
    if (!SelectionFloat.active || SelectionFloat.image === null) {
      return;
    }
    const z = zoom;
    sc.save();
    // 原位不参与目标的平移、缩放或旋转；仅普通矩形可以整框填白。
    const mask = SelectionFloat.sourceMask;
    if (mask !== null) {
      sc.drawImage(mask, SelectionFloat.srcX * z, SelectionFloat.srcY * z,
        SelectionFloat.srcW * z, SelectionFloat.srcH * z);
    } else {
      sc.fillStyle = '#FFFFFF';
      sc.fillRect(SelectionFloat.srcX * z, SelectionFloat.srcY * z,
        SelectionFloat.srcW * z, SelectionFloat.srcH * z);
    }
    const bx = paint.selectionActive ? paint.selX : SelectionFloat.srcX + SelectionFloat.dx;
    const by = paint.selectionActive ? paint.selY : SelectionFloat.srcY + SelectionFloat.dy;
    const cx = (bx + SelectionFloat.dstW / 2) * z;
    const cy = (by + SelectionFloat.dstH / 2) * z;
    if (SelectionFloat.rot !== 0) {
      sc.translate(cx, cy);
      sc.rotate(SelectionFloat.rot);
      sc.translate(-cx, -cy);
    }
    // 目标位置以「当前选框」为准（与用户看到的虚线框严格重合）
    const tx = paint.selectionActive ? paint.selX : SelectionFloat.srcX + SelectionFloat.dx;
    const ty = paint.selectionActive ? paint.selY : SelectionFloat.srcY + SelectionFloat.dy;
    sc.drawImage(SelectionFloat.image, tx * z, ty * z,
      SelectionFloat.dstW * z, SelectionFloat.dstH * z);
    sc.restore();
  }

  /** 若仍有浮动内容则落地（点击框外 / Esc / 切换工具 / 撤销重做前调用） */
  static commitIfActive(): boolean {
    if (!SelectionFloat.active) {
      return false;
    }
    return SelectionFloat.commit();
  }

  /** 提交变换（无实际变化则不产生历史）；调用方负责清理预览层 */
  static commit(): boolean {
    if (!SelectionFloat.active || SelectionFloat.image === null) {
      SelectionFloat.reset();
      return false;
    }
    // 渲染保留未裁切的坐标和尺寸（包括负坐标），只有落地后的选框取画布交集。
    const dx = paint.selectionActive ? paint.selX - SelectionFloat.srcX : SelectionFloat.dx;
    const dy = paint.selectionActive ? paint.selY - SelectionFloat.srcY : SelectionFloat.dy;
    const moved = dx !== 0 || dy !== 0
      || SelectionFloat.dstW !== SelectionFloat.srcW || SelectionFloat.dstH !== SelectionFloat.srcH
      || SelectionFloat.rot !== 0;
    if (moved) {
      const command = new MoveSelectionCommand(
        SelectionFloat.image as image.PixelMap,
        SelectionFloat.srcX, SelectionFloat.srcY, SelectionFloat.srcW, SelectionFloat.srcH,
        SelectionFloat.srcX + dx, SelectionFloat.srcY + dy,
        SelectionFloat.dstW, SelectionFloat.dstH, SelectionFloat.rot,
        SelectionFloat.selSnap !== null ? SelectionFloat.selSnap : SelectionSnapshot.capture(),
        SelectionSnapshot.capture().clippedToCanvas());
      SelectionFloat.reset();
      history.execute(command);
      return true;
    }
    SelectionFloat.reset();
    return moved;
  }

  /** 预览用整幅搬运：把选区像素按当前偏移搬到目标位置，原位置擦白 */
  private static translateInCanvas(ctx: CanvasRenderer, sel: SelectionSnapshot): void {
    const d = DocumentBitmap.density > 0 ? DocumentBitmap.density : 1;
    const docW = Math.max(1, Math.round(paint.canvasW));
    const docH = Math.max(1, Math.round(paint.canvasH));
    let img: ImageData;
    try {
      img = ctx.getImageData(0, 0, docW / d, docH / d);
    } catch (e) {
      return;
    }
    const w = img.width;
    const h = img.height;
    const data = img.data;
    const sw = SelectionFloat.srcW;
    const sh = SelectionFloat.srcH;
    const sx0 = SelectionFloat.srcX;
    const sy0 = SelectionFloat.srcY;
    const tx0 = sx0 + SelectionFloat.dx;
    const ty0 = sy0 + SelectionFloat.dy;
    const tmp = new Uint8ClampedArray(sw * sh * 4);
    for (let y = 0; y < sh; y++) {
      for (let x = 0; x < sw; x++) {
        if (!SelectionMask.hit(sel, sx0 + x, sy0 + y)) {
          continue;
        }
        const si = ((sy0 + y) * w + (sx0 + x)) * 4;
        const ti = (y * sw + x) * 4;
        tmp[ti] = data[si];
        tmp[ti + 1] = data[si + 1];
        tmp[ti + 2] = data[si + 2];
        tmp[ti + 3] = data[si + 3];
        data[si] = 255;
        data[si + 1] = 255;
        data[si + 2] = 255;
        data[si + 3] = 255;
      }
    }
    for (let y = 0; y < sh; y++) {
      const ty = ty0 + y;
      if (ty < 0 || ty >= h) {
        continue;
      }
      for (let x = 0; x < sw; x++) {
        const tx = tx0 + x;
        if (tx < 0 || tx >= w) {
          continue;
        }
        const ti = (y * sw + x) * 4;
        if (tmp[ti + 3] === 0) {
          continue;
        }
        const di = (ty * w + tx) * 4;
        data[di] = tmp[ti];
        data[di + 1] = tmp[ti + 1];
        data[di + 2] = tmp[ti + 2];
        data[di + 3] = tmp[ti + 3];
      }
    }
    try {
      ctx.putImageData(img, 0, 0);
    } catch (e2) {
    }
  }

  /** 放弃变换（未提交，画布像素未变，只需清预览） */
  static cancel(): void {
    SelectionFloat.reset();
  }

  static cancelTransform(): void {
    const source = SelectionFloat.selSnap;
    SelectionFloat.reset();
    if (source !== null) {
      source.restore();
    }
  }

  private static reset(): void {
    SelectionFloat.active = false;
    SelectionFloat.image = null;
    SelectionFloat.dx = 0;
    SelectionFloat.dy = 0;
    SelectionFloat.dstW = 0;
    SelectionFloat.dstH = 0;
    SelectionFloat.rot = 0;
    SelectionFloat.transforming = false;
    SelectionFloat.selSnap = null;
    const mask = SelectionFloat.sourceMask;
    SelectionFloat.sourceMask = null;
    if (mask !== null) {
      mask.release().catch(() => {});
    }
  }

  /**
   * 抬起时只遍历一次：浮块清掉未选中的像素，原位遮罩只填白选中的像素。
   * 按提交时相同的像素中心规则取样，不能用浮块的 alpha 推测选区形状。
   */
  private static maskToSelection(pm: image.PixelMap, sel: SelectionSnapshot): image.PixelMap | null {
    try {
      const size = pm.getImageInfoSync().size;
      const pw = size.width;
      const ph = size.height;
      const rowBytes = pm.getBytesNumberPerRow();
      const total = pm.getPixelBytesNumber();
      if (pw <= 0 || ph <= 0 || Math.round(rowBytes / pw) !== 4 || rowBytes < pw * 4 || total < rowBytes * ph) {
        return null;
      }
      const buf = new ArrayBuffer(total);
      pm.readPixelsToBufferSync(buf);
      const bytes = new Uint8Array(buf);
      const mask = new Uint32Array(pw * ph);
      for (let y = 0; y < ph; y++) {
        const docY = sel.y + Math.floor(y * sel.h / ph);
        const row = y * rowBytes;
        for (let x = 0; x < pw; x++) {
          const docX = sel.x + Math.floor(x * sel.w / pw);
          if (SelectionMask.hit(sel, docX, docY)) {
            mask[y * pw + x] = 0xFFFFFFFF;
          } else {
            const i = row + x * 4;
            bytes[i] = 0;
            bytes[i + 1] = 0;
            bytes[i + 2] = 0;
            bytes[i + 3] = 0;
          }
        }
      }
      pm.writeBufferToPixelsSync(buf);
      return image.createPixelMapFromPixelsSync(mask.buffer, { size: size });
    } catch (_e) {
      return null;
    }
  }
}
