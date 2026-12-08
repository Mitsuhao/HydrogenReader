import { common } from '@kit.AbilityKit';
import { fileIo, fileUri, picker } from '@kit.CoreFileKit';
import { text } from '@kit.ArkGraphics2D';
import { image } from '@kit.ImageKit';
import { isReaderAssetName } from './ReaderConfigStore';

/** Imports a private copy so picker grants and original files are not needed to reopen the reader. */
export class ReaderAssetStore {
  private readonly directory: string;
  private readonly context: common.UIAbilityContext;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
    this.directory = `${context.filesDir}/reader_assets`;
  }

  async selectAsset(font: boolean): Promise<string> {
    const options = new picker.DocumentSelectOptions();
    options.maxSelectNumber = 1;
    options.selectMode = picker.DocumentSelectMode.FILE;
    options.fileSuffixFilters = font ? ['.ttf', '.otf'] : ['.jpg', '.jpeg', '.png', '.webp'];
    const uris: string[] = await new picker.DocumentViewPicker(this.context).select(options);
    if (uris.length === 0) return '';
    const name: string = this.destinationName(uris[0].split('?')[0], font);
    const input: fileIo.File = await fileIo.open(uris[0], fileIo.OpenMode.READ_ONLY);
    try {
      this.checkSize((await fileIo.stat(input.fd)).size, font);
      await fileIo.copyFile(input.fd, `${this.directory}/${name}`);
      return name;
    } catch (error) {
      await this.removeAsset(name, font);
      throw new Error(error instanceof Error ? error.message : String(error));
    } finally {
      fileIo.closeSync(input);
    }
  }

  async saveThemeAsset(fileName: string, data: ArrayBuffer, font: boolean): Promise<string> {
    this.checkSize(data.byteLength, font);
    const name: string = this.destinationName(fileName, font);
    const output: fileIo.File = await fileIo.open(`${this.directory}/${name}`,
      fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
    try {
      try {
        if (await fileIo.write(output.fd, data) !== data.byteLength) throw new Error('阅读资源写入不完整');
      } finally {
        fileIo.closeSync(output);
      }
    } catch (error) {
      await this.removeAsset(name, font);
      throw new Error(error instanceof Error ? error.message : String(error));
    }
    return name;
  }

  async readAsset(name: string, font: boolean): Promise<ArrayBuffer> {
    if (!isReaderAssetName(name, font)) throw new Error('阅读资源标识无效');
    const file = await fileIo.open(`${this.directory}/${name}`, fileIo.OpenMode.READ_ONLY);
    try {
      const size: number = (await fileIo.stat(file.fd)).size;
      this.checkSize(size, font);
      const data = new ArrayBuffer(size);
      if (await fileIo.read(file.fd, data) !== size) throw new Error('阅读资源读取不完整');
      return data;
    } finally {
      fileIo.closeSync(file);
    }
  }

  private destinationName(fileName: string, font: boolean): string {
    const suffix: string = fileName.split('.').pop()?.toLowerCase() ?? '';
    const name: string = `${font ? 'font' : 'background'}_${Date.now()}_${Math.floor(Math.random() * 1000000)}.${suffix}`;
    if (!isReaderAssetName(name, font)) throw new Error('文件格式不受支持');
    if (!fileIo.accessSync(this.directory)) fileIo.mkdirSync(this.directory, true);
    return name;
  }

  private checkSize(size: number, font: boolean): void {
    if (size < 12 || size > (font ? 24 : 12) * 1024 * 1024) {
      throw new Error(font ? '字体文件为空或超过 24 MB' : '背景图片为空或超过 12 MB');
    }
  }

  async validateFont(name: string): Promise<void> {
    if (!isReaderAssetName(name, true)) throw new Error('字体标识无效');
    const path: string = `${this.directory}/${name}`;
    const file: fileIo.File = await fileIo.open(path, fileIo.OpenMode.READ_ONLY);
    try {
      const header = new ArrayBuffer(4);
      const count: number = await fileIo.read(file.fd, header);
      const signature: number = new DataView(header).getUint32(0);
      if (count !== 4 || (signature !== 0x00010000 && signature !== 0x4F54544F)) {
        throw new Error('无法识别字体，请选择有效的 TTF 或 OTF 文件');
      }
    } finally {
      fileIo.closeSync(file);
    }
  }

  async loadFont(name: string): Promise<string> {
    await this.validateFont(name);
    const alias: string = `Legado_${name.split('.')[0]}`;
    await text.FontCollection.getGlobalInstance().loadFont(alias, `file://${this.directory}/${name}`);
    return alias;
  }

  async loadBackground(name: string): Promise<string> {
    if (!isReaderAssetName(name, false)) throw new Error('背景标识无效');
    const path: string = `${this.directory}/${name}`;
    const file: fileIo.File = await fileIo.open(path, fileIo.OpenMode.READ_ONLY);
    try {
      const source: image.ImageSource = image.createImageSource(file.fd);
      try {
        const info: image.ImageInfo = await source.getImageInfo();
        const size: image.Size = info.size;
        if (size.width < 1 || size.height < 1 || size.width * size.height > 12000000) {
          throw new Error('背景图最多支持 1200 万像素');
        }
      } finally {
        await source.release();
      }
    } finally {
      fileIo.closeSync(file);
    }
    return fileUri.getUriFromPath(path);
  }

  async removeAsset(name: string, font: boolean): Promise<void> {
    if (isReaderAssetName(name, font)) {
      try {
        await fileIo.unlink(`${this.directory}/${name}`);
      } catch (_) {
        // A missing or busy copy does not invalidate the saved preference.
      }
    }
  }
}
