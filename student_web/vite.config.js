import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import react from '@vitejs/plugin-react';
import { defineConfig } from 'vitest/config';

/** Writes the service worker with the list of files this build is made of. */
const offlineShell = () => {
  let base = '/';
  return {
    name: 'offline-shell',
    apply: 'build',
    configResolved(config) { base = config.base; },
    generateBundle(_, bundle) {
      const fonts = ['Regular', 'Medium', 'SemiBold', 'Bold'].map((weight) => `fonts/IBMPlexSansArabic-${weight}.woff2`);
      const files = ['', ...Object.keys(bundle).filter((name) => /\.(js|css|webp)$/.test(name)), ...fonts, 'fonts/Amiri-Regular.woff2', 'fonts/Amiri-Bold.woff2', 'icons/bakir-192.png'].map((file) => `${base}${file}`);
      const source = readFileSync(new URL('./src/offline/sw.js', import.meta.url), 'utf8');
      const version = createHash('sha256').update(JSON.stringify(files) + source).digest('hex').slice(0, 12);
      this.emitFile({ type: 'asset', fileName: 'sw.js', source: source.replace('__VERSION__', version).replace('__BASE__', base).replace("['__FILES__']", JSON.stringify(files)) });
    },
  };
};

export default defineConfig({
  plugins: [react(), offlineShell()],
  // React changes rarely, so a returning student does not fetch it again with each release.
  build: { rolldownOptions: { output: { codeSplitting: { groups: [{ name: 'vendor', test: /node_modules/ }] } } } },
  server: { port: 5174, proxy: { '/api': { target: 'http://localhost:4000', changeOrigin: true } } },
  test: { environment: 'jsdom', globals: true, setupFiles: ['./src/test/setup.js'], include: ['tests/**/*.test.{js,jsx}'], css: false, restoreMocks: true },
});
