/**
 * 文档命名工具：从标题推导保存文件名、从 URI 取展示名。
 */
import { paint } from '../../model/PaintModel';

/** 文档默认基名：标题去掉 " - 画图" 与扩展名；空则"无标题" */
export function documentBaseName(): string {
  let t = paint.document.title;
  const suffix = ' - 画图';
  if (t.endsWith(suffix)) {
    t = t.substring(0, t.length - suffix.length);
  }
  t = t.trim();
  const dot = t.lastIndexOf('.');
  if (dot > 0) {
    t = t.substring(0, dot);
  }
  return t.length > 0 ? t : '无标题';
}

/** 从 URI / 路径里取文件名（去查询串与目录） */
export function nameFromUri(uri: string): string {
  let s = uri;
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
    return decoded.length > 0 ? decoded : '无标题';
  } catch (e) {
    return s.length > 0 ? s : '无标题';
  }
}
