import { spawnSync } from 'node:child_process';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

// Builds the admin dashboard into dist/admin so one Firebase site serves
// the landing at / and the dashboard at /admin.
const here = path.dirname(fileURLToPath(import.meta.url));
const dashboard = path.resolve(here, '../../dashboard');
const outDir = path.resolve(here, '../dist/admin');

const result = spawnSync(
  process.execPath,
  [
    path.join(dashboard, 'node_modules/vite/bin/vite.js'),
    'build',
    '--base=/admin/',
    `--outDir=${outDir}`,
    '--emptyOutDir',
  ],
  { cwd: dashboard, stdio: 'inherit' },
);

process.exit(result.status ?? 1);
