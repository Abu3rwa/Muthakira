/**
 * Copies what the two apps must share out of the Flutter app: texts, design
 * tokens and fonts. Run `npm run sync` after the Flutter app changes; a test
 * fails when the generated files no longer match their source.
 */
import { mkdir, readFile, writeFile } from 'node:fs/promises';
import { dirname, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
export const flutter = resolve(root, '../student_app');

const kebab = (name) => name.replace(/([a-z0-9])([A-Z])/g, '$1-$2').toLowerCase();
const hex = (argb) => {
  const value = argb.replace(/^0x/i, '');
  const alpha = value.slice(0, 2).toLowerCase();
  const rgb = `#${value.slice(2).toLowerCase()}`;
  return alpha === 'ff' ? rgb : `${rgb}${alpha}`;
};
const mustMatch = (text, pattern, what) => {
  const found = text.match(pattern);
  if (!found) throw new Error(`Could not find ${what} in the Flutter source`);
  return found;
};

function constantColours(tokens) {
  const colours = {};
  for (const [, name, value] of tokens.matchAll(/static const Color (\w+) = Color\((0x[0-9A-Fa-f]{8})\)/g)) {
    colours[name] = hex(value);
  }
  return colours;
}

function namedColours(block, colours) {
  const result = {};
  for (const [, name, token, literal] of block.matchAll(/(\w+):\s*(?:AppColors\.(\w+)|(?:const )?Color\((0x[0-9A-Fa-f]{8})\))/g)) {
    result[kebab(name)] = token ? colours[token] : hex(literal);
    if (!result[kebab(name)]) throw new Error(`Unknown colour ${token}`);
  }
  return result;
}

function numbers(tokens, className) {
  const body = mustMatch(tokens, new RegExp(`class ${className} \\{([\\s\\S]*?)\\n\\}`), className)[1];
  const result = {};
  for (const [, name, value] of body.matchAll(/static const double (\w+) = ([\d.]+);/g)) result[kebab(name)] = Number(value);
  return result;
}

/** Material 3 letter spacing, which the Flutter theme keeps unchanged. */
const TRACKING = {
  'title-medium': 0.15, 'title-small': 0.1, 'body-large': 0.5, 'body-medium': 0.25, 'body-small': 0.4,
  'label-large': 0.1, 'label-medium': 0.5, 'label-small': 0.5,
};
const DEFAULT_WEIGHT = { 'body-large': 400, 'body-medium': 400, 'body-small': 400 };
const DEFAULT_HEIGHT = { 'label-large': 1.43, 'label-medium': 1.33, 'label-small': 1.45 };

function typeScale(theme, tokens) {
  const type = numbers(tokens, 'AppType');
  const scale = {};
  const pattern = /(\w+): base\.\w+\?\.copyWith\(([^)]*)\)/g;
  for (const [, name, args] of theme.matchAll(pattern)) {
    const key = kebab(name);
    const size = mustMatch(args, /fontSize: ([\w.]+)/, `${name} size`)[1];
    const height = args.match(/height: ([\d.]+)/)?.[1];
    const weight = args.match(/FontWeight\.w(\d+)/)?.[1];
    scale[key] = {
      size: size.startsWith('AppType.') ? type[kebab(size.slice(8))] : Number(size),
      height: Number(height ?? DEFAULT_HEIGHT[key]),
      weight: Number(weight ?? DEFAULT_WEIGHT[key]),
      tracking: TRACKING[key] ?? 0,
    };
  }
  return scale;
}

/** The "Manuscript Library" look: its colours for one theme and its type roles. */
function manuscript(source, tokens, colours, mode) {
  const body = mustMatch(source, /static ManuscriptTheme _build\(([\s\S]*?)\n  \}\n/, 'manuscript theme')[1];
  const values = {};
  const value = (text) => {
    const literal = text.match(/Color\((0x[0-9A-Fa-f]{8})\)/);
    return literal ? hex(literal[1]) : colours[text.match(/AppColors\.(\w+)/)?.[1]];
  };
  const set = (name, text) => {
    const [, dark, light] = text.match(/isDark\s*\?\s*([\s\S]+?)\s*:\s*([\s\S]+)/) ?? [null, text, text];
    const colour = value(mode === 'dark' ? dark : light);
    if (colour) values[kebab(name)] ??= colour;
  };
  for (const [, name, text] of body.matchAll(/(?:final|const) Color (\w+) = ([^;]+);/g)) set(name, text);
  for (const [, name, text] of body.matchAll(/^      (\w+): ((?:isDark|const Color|Color)[^,]*?),$/gm)) set(name, text);
  // The home tab names a few more of the same family.
  const home = namedColours(mustMatch(tokens, new RegExp(`ManuscriptColors ${mode} = ManuscriptColors\\(([\\s\\S]*?)\\n  \\);`), `${mode} home colours`)[1], colours);
  for (const name of ['gold-light', 'resume-track', 'resume-on-gold', 'resume-shadow']) values[name] = home[name];
  return values;
}

function manuscriptType(source) {
  const roles = {};
  for (const [, name, args] of source.matchAll(/^      (\w+): _reading\(([\s\S]*?)\),$/gm)) {
    const [family, size, ink] = args.split(',').map((part) => part.trim());
    roles[kebab(name)] = {
      display: family === 'naskh', size: Number(size), ink: kebab(ink),
      weight: Number(args.match(/FontWeight\.w(\d+)/)?.[1] ?? 700), height: Number(args.match(/height: ([\d.]+)/)[1]),
    };
  }
  return roles;
}

/** The five jewel-toned book covers, and the tab colour of each on an exam card. */
function books(tokens, studyUi) {
  const result = {};
  for (const [, name, cover, muted] of tokens.matchAll(/BookPalette (\w+) = BookPalette\(\s*background: Color\((\w+)\),\s*muted: Color\((\w+)\)/g)) result[name] = { cover: hex(cover), muted: hex(muted) };
  for (const [, name, light, dark] of studyUi.matchAll(/BookPalette\.(\w+),\s*Color\((\w+)\),\s*Color\((\w+)\)/g)) Object.assign(result[name], { light: hex(light), dark: hex(dark) });
  return result;
}

export async function readDesign() {
  const [tokens, semantic, theme, pages, studyUi] = await Promise.all(
    ['core/theme/tokens.dart', 'core/theme/semantic_colors.dart', 'core/theme/app_theme.dart', 'core/theme/manuscript.dart', 'features/subjects/presentation/study_ui.dart'].map((file) =>
      readFile(resolve(flutter, 'lib', file), 'utf8')),
  );
  const colours = constantColours(tokens);
  const scheme = (mode) => namedColours(
    mustMatch(theme, new RegExp(`_${mode}Scheme = ColorScheme\\(([\\s\\S]*?)\\n  \\);`), `${mode} scheme`)[1], colours);
  const meaning = (mode) => namedColours(
    mustMatch(semantic, new RegExp(`SemanticColors ${mode} = SemanticColors\\(([\\s\\S]*?)\\n  \\);`), `${mode} semantic colours`)[1], colours);
  return {
    light: { ...scheme('light'), ...meaning('light') },
    dark: { ...scheme('dark'), ...meaning('dark') },
    spacing: numbers(tokens, 'AppSpacing'),
    radii: numbers(tokens, 'AppRadii'),
    type: numbers(tokens, 'AppType'),
    scale: typeScale(theme, tokens),
    manuscript: { light: manuscript(pages, tokens, colours, 'light'), dark: manuscript(pages, tokens, colours, 'dark'), type: manuscriptType(pages) },
    books: books(tokens, studyUi),
  };
}

export function renderCss(design) {
  const colours = (set) => Object.entries(set).map(([name, value]) => `  --${name}: ${value};`).join('\n');
  const lengths = (prefix, set) => Object.entries(set).map(([name, value]) => `  --${prefix}-${name}: ${value}px;`).join('\n');
  const type = Object.entries(design.scale).map(([name, value]) => `.t-${name} {
  font-size: calc(${value.size}px * var(--text-scale));
  line-height: ${value.height};
  font-weight: ${value.weight};
  letter-spacing: ${value.tracking ? `calc(${value.tracking}px * var(--tracking))` : 'normal'};
}`).join('\n\n');
  const pages = (mode) => Object.entries(design.manuscript[mode]).map(([name, value]) => `  --ms-${name}: ${value};`).join('\n');
  const covers = Object.entries(design.books).map(([name, { cover, muted }]) => `.book-${name} { --cover: ${cover}; --cover-muted: ${muted}; --tab: var(--tab-${name}); }`).join('\n');
  const tabs = (mode) => Object.entries(design.books).map(([name, book]) => `  --tab-${name}: ${book[mode]};`).join('\n');
  const roles = Object.entries(design.manuscript.type).map(([name, role]) => `.m-${name} { ${role.display ? 'font-family: var(--display-font); ' : ''}font-size: calc(${role.size}px * var(--text-scale)); line-height: ${role.height}; font-weight: ${role.weight}; letter-spacing: 0; color: var(--ms-${role.ink}); }`).join('\n');
  return `/* Generated from the Flutter app by scripts/sync-from-flutter.mjs. Do not edit. */
:root {
  color-scheme: light;
${colours(design.light)}

${pages('light')}

${tabs('light')}

${lengths('space', design.spacing)}

${lengths('radius', design.radii)}

  --reading-size: ${design.type['reading-size']}px;
  --reading-size-long: ${design.type['reading-size-long']}px;
  --reading-line-height: ${design.type['reading-line-height']};
  --nav-label-size: ${design.type['nav-label-size']}px;
}

:root[data-theme='dark'] {
  color-scheme: dark;
${colours(design.dark)}

${pages('dark')}

${tabs('dark')}
}

${type}

${roles}

${covers}
`;
}

/** The app was renamed after these files were written; only the name changes. */
const RENAMED = ['appName', 'termsBody', 'aboutBody', 'privacyBody'];

export async function readTexts(language) {
  const arb = JSON.parse(await readFile(resolve(flutter, `l10n/app_${language}.arb`), 'utf8'));
  const texts = Object.fromEntries(Object.entries(arb).filter(([key]) => !key.startsWith('@')));
  for (const key of RENAMED) {
    texts[key] = language === 'ar' ? texts[key].replaceAll('مذكرة', 'باكر') : texts[key].replaceAll('Mothakira', 'Bakir');
  }
  return texts;
}

const FONTS = ['Amiri-Regular', 'Amiri-Bold', 'IBMPlexSansArabic-Regular', 'IBMPlexSansArabic-Medium', 'IBMPlexSansArabic-SemiBold', 'IBMPlexSansArabic-Bold'];

async function main() {
  await writeFile(resolve(root, 'src/theme/tokens.css'), renderCss(await readDesign()));
  for (const language of ['ar', 'en']) {
    await writeFile(resolve(root, `src/l10n/${language}.json`), `${JSON.stringify(await readTexts(language), null, 2)}\n`);
  }
  const { default: woff2 } = await import('wawoff2');
  await mkdir(resolve(root, 'public/fonts'), { recursive: true });
  for (const font of FONTS) {
    const source = await readFile(resolve(flutter, `assets/fonts/${font}.ttf`));
    await writeFile(resolve(root, `public/fonts/${font}.woff2`), await woff2.compress(source));
  }
}

if (import.meta.url === pathToFileURL(process.argv[1] ?? '').href) {
  await main();
  process.exit(0);
}
