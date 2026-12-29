import { configure } from '@testing-library/react';
import '@testing-library/jest-dom/vitest';
import { cleanup } from '@testing-library/react';
import { afterEach } from 'vitest';
import { forget } from '../core/kept.js';

window.scrollTo = () => {};
window.matchMedia ??= () => ({ matches: false, addEventListener() {}, removeEventListener() {} });
afterEach(() => { cleanup(); localStorage.clear(); forget(); });

// Screens load when they are opened, which takes longer on a busy machine.
configure({ asyncUtilTimeout: 4000 });
