import { spawnSync } from 'node:child_process';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

// Builds the student web app into dist/app and the admin dashboard into
// dist/admin, so one Firebase site serves the landing at /, the app at /app
// and the dashboard at /admin.
const here = path.dirname(fileURLToPath(import.meta.url));

for (const [folder, route] of [['student_web', 'app'], ['dashboard', 'admin']]) {
  const source = path.resolve(here, '../..', folder);
  const result = spawnSync(
    process.execPath,
    [
      path.join(source, 'node_modules/vite/bin/vite.js'),
      'build',
      `--base=/${route}/`,
      `--outDir=${path.resolve(here, '../dist', route)}`,
      '--emptyOutDir',
    ],
    { cwd: source, stdio: 'inherit' },
  );
  if (result.status !== 0) process.exit(result.status ?? 1);
}
