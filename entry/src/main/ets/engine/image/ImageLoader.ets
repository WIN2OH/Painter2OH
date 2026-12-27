/**
 * 图片解码（系统 ImageKit）。
 *
 * 目标：把「系统选择器返回的 URI / 沙箱路径」变成可直接画的 PixelMap。
 * 稳定性要点（模拟器性能差，大图易卡死/OOM）：
 * 1. 全异步：fs.open / getImageInfo / createPixelMap 都是 Promise 接口，主线程不阻塞；
 * 2. 先读尺寸再按上限降采样（只缩小不放大），杜绝整张原图解码进内存；
 * 3. 解码失败（多为内存不足）自动降一半尺寸重试一次；
 * 4. finally 里释放 ImageSource 与 fd，避免句柄泄漏。
 */
import { image } from '@kit.ImageKit';
import { fileIo as fs } from '@kit.CoreFileKit';

/** 解码结果（PixelMap + 实际像素尺寸 + 展示名） */
export class DecodedImage {
  pixelMap: image.PixelMap;
  width: number;
  height: number;
  name: string;
  /** 是否含真正透明的像素（打开时据此自动隐藏背景色） */
  hasAlpha: boolean = false;

  constructor(pixelMap: image.PixelMap, width: number, height: number, name: string) {
    this.pixelMap = pixelMap;
    this.width = width;
    this.height = height;
    this.name = name;
  }
}

/**
 * 扫描 alpha 通道判断是否存在透明像素。
 * 抽样步长按总像素自适应（大图隔行采样），避免打开大图时逐像素扫描卡住 UI；
 * 读不到像素时返回 false（保守按不透明处理，宁可保留背景色也不误隐藏）。
 */
function detectAlpha(pm: image.PixelMap, w: number, h: number): boolean {
  try {
    const rowBytes = pm.getBytesNumberPerRow();
    const total = pm.getPixelBytesNumber();
    if (w <= 0 || h <= 0 || rowBytes < w * 4 || total < rowBytes * h) {
      return false;
    }
    const buf = new ArrayBuffer(total);
    pm.readPixelsToBufferSync(buf);
    const bytes = new Uint8Array(buf);
    // 最多采样约 200 万像素：4 字节/像素 × 200 万 ≈ 8MB 扫描量
    const step = Math.max(1, Math.floor(Math.sqrt((w * h) / 2000000)));
    for (let y = 0; y < h; y += step) {
      const row = y * rowBytes;
      for (let x = 0; x < w; x += step) {
        if (bytes[row + x * 4 + 3] < 255) {
          return true;
        }
      }
    }
    return false;
  } catch (e) {
    return false;
  }
}

/** 从 URI / 路径里取文件名（去掉查询串与目录），失败回退"图片" */
function displayName(source: string): string {
  let s = source;
  const q = s.indexOf('?');
  if (q >= 0) {
    s = s.substring(0, q);
  }
  const slash = Math.max(s.lastIndexOf('/'), s.lastIndexOf('\\'));
  if (slash >= 0) {
    s = s.substring(slash + 1);
  }
  try {
    const decoded = decodeURIComponent(s);
    return decoded.length > 0 ? decoded : '图片';
  } catch (e) {
    return s.length > 0 ? s : '图片';
  }
}

/** 按目标尺寸解码一次（失败降一半重试，兼顾内存不足场景） */
async function decodeAt(src: image.ImageSource, w: number, h: number): Promise<image.PixelMap> {
  try {
    const options: image.DecodingOptions = {
      desiredSize: { width: w, height: h },
      desiredPixelFormat: image.PixelMapFormat.RGBA_8888,
      editable: false
    };
    return await src.createPixelMap(options);
  } catch (e) {
    const w2 = Math.max(1, Math.floor(w / 2));
    const h2 = Math.max(1, Math.floor(h / 2));
    const retry: image.DecodingOptions = {
      desiredSize: { width: w2, height: h2 },
      desiredPixelFormat: image.PixelMapFormat.RGBA_8888,
      editable: false
    };
    return await src.createPixelMap(retry);
  }
}

/**
 * 解码图片。
 * @param source  图片 URI（picker 返回）或沙箱绝对路径
 * @param maxDim  长边上限（<=0 不限制；内存保护用）
 * @param fitW    期望目标宽（<=0 不限制；"导入到画布"按画布尺寸解码，省内存）
 * @param fitH    期望目标高
 */
export async function decodeImage(source: string, maxDim: number, fitW: number, fitH: number): Promise<DecodedImage> {
  const name = displayName(source);
  let file: fs.File | null = null;
  let src: image.ImageSource | null = null;
  try {
    try {
      file = await fs.open(source, fs.OpenMode.READ_ONLY);
    } catch (e) {
      throw new Error('无法打开所选图片');
    }
    src = image.createImageSource(file.fd);
    if (src === null || src === undefined) {
      throw new Error('无法识别的图片格式');
    }
    const info = await src.getImageInfo();
    const ow = info.size.width;
    const oh = info.size.height;
    if (ow <= 0 || oh <= 0) {
      throw new Error('图片尺寸异常');
    }
    let scale = 1;
    if (maxDim > 0) {
      scale = Math.min(scale, maxDim / Math.max(ow, oh));
    }
    if (fitW > 0) {
      scale = Math.min(scale, fitW / ow);
    }
    if (fitH > 0) {
      scale = Math.min(scale, fitH / oh);
    }
    scale = Math.min(1, Math.max(0.01, scale));
    const tw = Math.max(1, Math.round(ow * scale));
    const th = Math.max(1, Math.round(oh * scale));
    const pm = await decodeAt(src, tw, th);
    // 解码器可能对 desiredSize 做偶数对齐，以实际结果为准（画布尺寸必须与像素严格一致）；
    // 个别机型 getImageInfoSync 可能抛错，此时回退到请求尺寸。
    let gotW = tw;
    let gotH = th;
    try {
      const got = pm.getImageInfoSync();
      gotW = got.size.width;
      gotH = got.size.height;
    } catch (e) {
    }
    const decoded = new DecodedImage(pm, gotW, gotH, name);
    decoded.hasAlpha = detectAlpha(pm, gotW, gotH);
    return decoded;
  } finally {
    if (src !== null) {
      try {
        await src.release();
      } catch (e) {
      }
    }
    if (file !== null) {
      try {
        await fs.close(file);
      } catch (e) {
      }
    }
  }
}
