import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import { App, createRouter } from './app/App.jsx';
import { setTransport } from './core/api.js';
import { env } from './core/env.js';
import { watchPrefs } from './core/prefs.js';
import './theme/tokens.css';
import './theme/base.css';
import './theme/manuscript.css';
import './theme/lessons.css';

async function start() {
  watchPrefs();
  if (import.meta.env.VITE_FAKE_API === '1' && env.fakeApi) {
    const { createFakeServer } = await import('./dev/fakeServer.js');
    setTransport(createFakeServer().fetch);
  }
  createRoot(document.getElementById('root')).render(<StrictMode><App router={createRouter()} /></StrictMode>);
}

void start();

// The offline copy is fetched after the page is up, never in its way.
if (import.meta.env.PROD && 'serviceWorker' in navigator) {
  window.addEventListener('load', () => { navigator.serviceWorker.register(`${import.meta.env.BASE_URL}sw.js`).catch(() => {}); });
}
