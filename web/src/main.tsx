import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';

import 'virtual:uno.css';
import './styles/base.css';

import { App } from './App';
import { ErrorBoundary } from './components/ErrorBoundary';
import { isBrowser } from './lib/nui';

// In game the page is transparent over the world. In a browser tab that means
// judging a dark interface against white, so the preview gets a backdrop.
// Stripped from the shipped bundle.
if (import.meta.env.DEV && isBrowser) {
  document.body.style.background =
    'radial-gradient(circle at 50% 30%, #1a1a1a 0%, #050505 70%)';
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
