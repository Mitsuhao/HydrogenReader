import { image } from '@kit.ImageKit';
import { util } from '@kit.ArkTS';

const EDGE: number = 32;
const GAUSSIAN: number[] = [1, 8, 28, 56, 70, 56, 28, 8, 1];

/** A separable Gaussian approximation on a thumbnail. The output is static while scrolling. */
export function gaussianCoverPixels(pixels: Uint8Array, width: number, height: number, stride: number): ArrayBuffer {
  const horizontal = new Uint8Array(width * height * 4);
  const output = new ArrayBuffer(width * height * 4);
  const blurred = new Uint8Array(output);
  for (let y = 0; y < height; y++) {
    for (let x = 0; x < width; x++) {
      for (let channel = 0; channel < 4; channel++) {
        let sum = 0;
        for (let i = 0; i < GAUSSIAN.length; i++) {
          const sample = Math.max(0, Math.min(width - 1, x + i - 4));
          sum += pixels[y * stride + sample * 4 + channel] * GAUSSIAN[i];
        }
        horizontal[(y * width + x) * 4 + channel] = Math.round(sum / 256);
      }
    }
  }
  for (let y = 0; y < height; y++) {
    for (let x = 0; x < width; x++) {
      for (let channel = 0; channel < 4; channel++) {
        let sum = 0;
        for (let i = 0; i < GAUSSIAN.length; i++) {
          const sample = Math.max(0, Math.min(height - 1, y + i - 4));
          sum += horizontal[(sample * width + x) * 4 + channel] * GAUSSIAN[i];
        }
        blurred[(y * width + x) * 4 + channel] = Math.round(sum / 256);
      }
    }
  }
  return output;
}

export async function makeCoverBackdrop(bitmap: image.PixelMap | null, localPath: string): Promise<image.PixelMap | null> {
  let thumbnail: image.PixelMap | null = null;
  let source: image.ImageSource | null = null;
  try {
    if (bitmap !== null) {
      const size = bitmap.getImageInfoSync().size;
      const scale = Math.min(1, EDGE / Math.max(size.width, size.height));
      thumbnail = await bitmap.createScaledPixelMap(Math.max(1, Math.round(size.width * scale)) / size.width,
        Math.max(1, Math.round(size.height * scale)) / size.height);
    } else if (localPath) {
      if (/^data:image\/(?:jpeg|png|gif|webp);base64,/i.test(localPath)) {
        const bytes = new util.Base64Helper().decodeSync(localPath.slice(localPath.indexOf(',') + 1));
        source = image.createImageSource(bytes.buffer);
      } else {
        source = image.createImageSource(localPath);
      }
      const size = (await source.getImageInfo()).size;
      if (size.width < 1 || size.height < 1 || size.width * size.height > 32000000) return null;
      const scale = Math.min(1, EDGE / Math.max(size.width, size.height));
      thumbnail = await source.createPixelMap({ desiredPixelFormat: image.PixelMapFormat.RGBA_8888,
        desiredSize: { width: Math.max(1, Math.round(size.width * scale)), height: Math.max(1, Math.round(size.height * scale)) } });
    }
    if (thumbnail === null) return null;
    const info = thumbnail.getImageInfoSync();
    const format = info.pixelFormat;
    if (format !== image.PixelMapFormat.RGBA_8888 && format !== image.PixelMapFormat.BGRA_8888) return null;
    const width = info.size.width;
    const height = info.size.height;
    if (width < 1 || height < 1 || width > EDGE || height > EDGE) return null;
    const stride = thumbnail.getBytesNumberPerRow();
    const buffer = new ArrayBuffer(stride * height);
    await thumbnail.readPixelsToBuffer(buffer);
    return await image.createPixelMap(gaussianCoverPixels(new Uint8Array(buffer), width, height, stride), {
      size: { width: width, height: height }, srcPixelFormat: format, pixelFormat: format, alphaType: info.alphaType
    });
  } finally {
    await thumbnail?.release().catch(() => {});
    await source?.release().catch(() => {});
  }
}
