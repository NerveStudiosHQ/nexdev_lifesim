import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';

import 'virtual:uno.css';
import './styles/base.css';

import { App } from './App';
import { ErrorBoundary } from './components/ErrorBoundary';
import { isBrowser } from './lib/nui';

// In game the page is transparent over the lit world. A browser tab has no
// world behind it, so the preview paints a stand-in. It stays mid-tone rather
// than black: the interface is dark, and against black its surfaces, hairlines
// and shadows all disappear, which is exactly what this preview exists to
// judge. Stripped from the shipped bundle.
if (import.meta.env.DEV && isBrowser) {
  document.body.style.background =
    'linear-gradient(180deg, #7d97ac 0%, #9aa9ac 45%, #6e6a5e 63%, #4a4740 100%)';
}

const container = document.getElementById('root');

if (!container) {
  throw new Error('#root is missing from index.html');
}

createRoot(container).render(
  <StrictMode>
    <ErrorBoundary>
      <App />
    </ErrorBoundary>
  </StrictMode>,
);
