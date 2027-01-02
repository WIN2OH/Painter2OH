/** Export formats supported by the app; encoder MIME is always explicit. */
import { image } from '@kit.ImageKit';

export type ImageExportFormat = 'png' | 'jpeg' | 'bmp' | 'gif' | 'webp' | 'heic' | 'tiff';
export type SaveAsFormat = ImageExportFormat | 'other';

export class ImageExportFormats {
  static extension(format: ImageExportFormat): string {
    switch (format) {
      case 'jpeg': return '.jpg';
      case 'bmp': return '.bmp';
      case 'gif': return '.gif';
      case 'webp': return '.webp';
      case 'heic': return '.heic';
      case 'tiff': return '.tiff';
      default: return '.png';
    }
  }

  static mime(format: ImageExportFormat): string {
    switch (format) {
      case 'jpeg': return 'image/jpeg';
      case 'bmp': return 'image/bmp';
      case 'gif': return 'image/gif';
      case 'webp': return 'image/webp';
      case 'heic': return 'image/heic';
      case 'tiff': return 'image/tiff';
      case 'png': return 'image/png';
    }
  }

  static label(format: ImageExportFormat): string {
    switch (format) {
      case 'jpeg': return 'JPEG 图片';
      case 'bmp': return 'BMP 位图';
      case 'gif': return 'GIF 图片';
      case 'webp': return 'WebP 图片';
      case 'heic': return 'HEIC 图片';
      case 'tiff': return 'TIFF 图片';
      default: return 'PNG 图片';
    }
  }

  static fromPath(uri: string): ImageExportFormat | null {
    const end = uri.indexOf('?') >= 0 ? uri.indexOf('?') : uri.length;
    const dot = uri.lastIndexOf('.', end);
    if (dot < 0) { return null; }
    const ext = uri.substring(dot, end).toLowerCase();
    switch (ext) {
      case '.png': return 'png';
      case '.jpg':
      case '.jpeg': return 'jpeg';
      case '.bmp': return 'bmp';
      case '.gif': return 'gif';
      case '.webp': return 'webp';
      case '.heic':
      case '.heif': return 'heic';
      case '.tif':
      case '.tiff': return 'tiff';
      default: return null;
    }
  }

  static async supported(): Promise<ImageExportFormat[]> {
    const packer = image.createImagePacker();
    const result: ImageExportFormat[] = [];
    try {
      const formats = packer.supportedFormats;
      if (formats.indexOf('image/png') >= 0) { result.push('png'); }
      if (formats.indexOf('image/jpeg') >= 0) { result.push('jpeg'); }
      result.push('bmp');
      // GIF uses the API-18 PixelMap-sequence encoder, not packToData's single-image formats.
      result.push('gif');
      if (formats.indexOf('image/webp') >= 0) { result.push('webp'); }
      if (formats.indexOf('image/heic') >= 0 || formats.indexOf('image/heif') >= 0) { result.push('heic'); }
      if (formats.indexOf('image/tiff') >= 0) { result.push('tiff'); }
      return result;
    } finally {
      await packer.release();
    }
  }
}

/** BMP 24-bit BI_RGB, bottom-up rows and DWORD row alignment. */
export function encodeBmp24(pm: image.PixelMap): ArrayBuffer {
  const info = pm.getImageInfoSync();
  const width = info.size.width;
  const height = info.size.height;
  const rowBytes = pm.getBytesNumberPerRow();
  const sourceBytes = pm.getPixelBytesNumber();
  const rgba = info.pixelFormat === image.PixelMapFormat.RGBA_8888;
  const bgra = info.pixelFormat === image.PixelMapFormat.BGRA_8888;
  if (width <= 0 || height <= 0 || (!rgba && !bgra) || rowBytes < width * 4
    || sourceBytes < rowBytes * height) {
    throw new Error('BMP 像素数据无效');
  }
  const outputStride = Math.ceil(width * 3 / 4) * 4;
  const imageBytes = outputStride * height;
  const fileBytes = 54 + imageBytes;
  if (!Number.isSafeInteger(fileBytes) || fileBytes > 0x7FFFFFFF) {
    throw new Error('BMP 图像尺寸过大');
  }
  const srcBuffer = new ArrayBuffer(sourceBytes);
  pm.readPixelsToBufferSync(srcBuffer);
  const src = new Uint8Array(srcBuffer);
  const out = new ArrayBuffer(fileBytes);
  const bytes = new Uint8Array(out);
  const view = new DataView(out);
  bytes[0] = 0x42;
  bytes[1] = 0x4D;
  view.setUint32(2, fileBytes, true);
  view.setUint32(10, 54, true);
  view.setUint32(14, 40, true);
  view.setInt32(18, width, true);
  view.setInt32(22, height, true);
  view.setUint16(26, 1, true);
  view.setUint16(28, 24, true);
  view.setUint32(34, imageBytes, true);
  // PixelMap may align each source row; use the SDK-reported byte stride verbatim.
  const stride = rowBytes;
  for (let y = 0; y < height; y++) {
    const srcRow = y * stride;
    const dstRow = 54 + (height - 1 - y) * outputStride;
    for (let x = 0; x < width; x++) {
      const si = srcRow + x * 4;
      const di = dstRow + x * 3;
      const blue = rgba ? src[si + 2] : src[si];
      const green = src[si + 1];
      const red = rgba ? src[si] : src[si + 2];
      const alpha = src[si + 3];
      // White matte prevents transparent canvas pixels becoming black in opaque BMP.
      bytes[di] = Math.round((blue * alpha + 255 * (255 - alpha)) / 255);
      bytes[di + 1] = Math.round((green * alpha + 255 * (255 - alpha)) / 255);
      bytes[di + 2] = Math.round((red * alpha + 255 * (255 - alpha)) / 255);
    }
  }
  return out;
}
