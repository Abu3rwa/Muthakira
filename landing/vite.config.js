import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

// Single-page site: inline the one CSS bundle so it never blocks first paint.
function inlineCss() {
  return {
    name: 'inline-css',
    apply: 'build',
    enforce: 'post',
    generateBundle(_options, bundle) {
      const html = Object.values(bundle).find((item) => item.fileName?.endsWith('.html'));
      if (!html) return;
      for (const [fileName, item] of Object.entries(bundle)) {
        if (!fileName.endsWith('.css') || typeof item.source !== 'string') continue;
        const linkRe = new RegExp(
          `<link[^>]*href="[^"]*${fileName.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}"[^>]*>`,
        );
        if (!linkRe.test(html.source)) continue;
        html.source = html.source.replace(linkRe, () => `<style>${item.source}</style>`);
        delete bundle[fileName];
      }
    },
  };
}

export default defineConfig({
  plugins: [react(), inlineCss()],
  server: {
    port: 5173,
    proxy: {
      '/api': { target: process.env.API_PROXY_TARGET || 'http://localhost:4000', changeOrigin: true },
    },
  },
  build: { target: 'es2019' },
});
