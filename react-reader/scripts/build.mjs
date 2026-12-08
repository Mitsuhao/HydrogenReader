import { copyFile, mkdir } from 'node:fs/promises';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { build, context } from 'esbuild';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const mode = process.argv[2] ?? 'build';
const dev = mode === 'dev';
const output = join(root, dev ? '.dev' : 'dist');
const filenames = ['index.html', 'reader.js', 'reader.css'];

await mkdir(output, { recursive: true });
await copyFile(join(root, 'index.html'), join(output, 'index.html'));

const options = {
  absWorkingDir: root,
  entryPoints: { reader: 'src/main.jsx' },
  outdir: output,
  bundle: true,
  // IIFE 让 ArkWeb 用普通相对脚本加载，避免本地协议的 ES Module 跨域限制。
  format: 'iife',
  platform: 'browser',
  target: ['chrome90'],
  jsx: 'automatic',
  minify: !dev,
  sourcemap: dev,
  define: { 'process.env.NODE_ENV': JSON.stringify(dev ? 'development' : 'production') },
};

if (dev) {
  const compiler = await context(options);
  await compiler.watch();
  const server = await compiler.serve({
    host: '127.0.0.1',
    port: Number(process.env.READER_DEV_PORT || 4173),
    servedir: output,
  });
  console.log('React 阅读预览 http://127.0.0.1:' + server.port);
} else {
  await build(options);
  if (mode === 'harmony') {
    const rawfile = resolve(root, '../harmony-shell/entry/src/main/resources/rawfile/reader');
    await mkdir(rawfile, { recursive: true });
    // 只同步本入口的三个产物，保留壳工程原有 rawfile。
    for (const filename of filenames) {
      await copyFile(join(output, filename), join(rawfile, filename));
    }
  }
}
