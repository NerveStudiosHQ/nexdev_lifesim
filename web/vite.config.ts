import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';
import UnoCSS from 'unocss/vite';

// FiveM serves the NUI from a CEF build around Chromium 103, so everything is
// transpiled down to that target and nothing is fetched from a CDN at runtime.
const CEF_TARGET = 'chrome103';

export default defineConfig({
  plugins: [react(), UnoCSS()],

  // NUI loads the page from a resource relative path, never from a web root.
  base: './',

  build: {
    outDir: 'build',
    emptyOutDir: true,
    target: CEF_TARGET,
    assetsDir: 'assets',
    // Sourcemaps are useless inside CEF and inflate the resource.
    sourcemap: false,
    // One bundle: CEF has no HTTP/2 multiplexing here and dynamic imports add
    // a failure mode for no benefit at this size.
    modulePreload: false,
    cssCodeSplit: false,
  },

  esbuild: {
    target: CEF_TARGET,
  },

  optimizeDeps: {
    esbuildOptions: {
      target: CEF_TARGET,
    },
  },

  server: {
    port: 3000,
  },
});
