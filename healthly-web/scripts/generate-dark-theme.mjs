// Генератор тёмной темы: npm run theme:dark → app/dark-theme.css
//
// Почему генератор: цвета в проекте заданы прямо в классах Tailwind (bg-[#f7f7f2], text-[#6b756e], bg-white…),
// их больше сотни, и переписывать каждый компонент на dark:-варианты долго и легко что-то пропустить.
// Скрипт находит все цветовые классы в app/ и components/ и для каждого пишет правило `html.dark .класс { … }`:
//   • светлые фоны (кремовый, белый, мятный) → тёмные поверхности того же оттенка (страница темнее карточек);
//   • тёмный текст → светлый, приглушённый серый остаётся приглушённым (порядок контраста сохраняется);
//   • средние «акцентные» цвета (оливковые кнопки, терракота) почти не меняются;
//   • белый текст на кнопках остаётся белым.
// Классы с префиксами (hover:, sm:, focus-visible: …) тоже переопределяются — иначе базовое тёмное правило
// (оно вне @layer, поэтому сильнее утилит Tailwind) перебило бы, например, sm:bg-transparent.
// После добавления новых цветов в классах — запустить снова и закоммитить app/dark-theme.css.

import { readdirSync, readFileSync, statSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = fileURLToPath(new URL('..', import.meta.url));
const SOURCES = ['app', 'components', 'lib'];
const OUTPUT = join(ROOT, 'app', 'dark-theme.css');

// Цвета палитры Tailwind, которые встречаются в проекте (остальные — предупреждение)
const NAMED = {
  white: '#ffffff', black: '#000000',
  'red-50': '#fef2f2', 'red-100': '#fee2e2', 'red-200': '#fecaca', 'red-300': '#fca5a5', 'red-400': '#f87171', 'red-500': '#ef4444',
  'red-600': '#dc2626', 'red-700': '#b91c1c', 'red-800': '#991b1b', 'red-900': '#7f1d1d',
  'amber-50': '#fffbeb', 'amber-100': '#fef3c7', 'amber-200': '#fde68a', 'amber-300': '#fcd34d', 'amber-500': '#f59e0b',
  'amber-600': '#d97706', 'amber-700': '#b45309', 'amber-800': '#92400e', 'amber-900': '#78350f',
  'emerald-50': '#ecfdf5', 'emerald-100': '#d1fae5', 'emerald-500': '#10b981', 'emerald-600': '#059669', 'emerald-700': '#047857',
  'green-50': '#f0fdf4', 'green-100': '#dcfce7', 'green-600': '#16a34a', 'green-700': '#15803d',
  'orange-50': '#fff7ed', 'orange-100': '#ffedd5', 'orange-600': '#ea580c', 'orange-700': '#c2410c',
  'yellow-50': '#fefce8', 'yellow-100': '#fef9c3', 'yellow-700': '#a16207',
  'gray-50': '#f9fafb', 'gray-100': '#f3f4f6', 'gray-200': '#e5e7eb', 'gray-300': '#d1d5db', 'gray-400': '#9ca3af', 'gray-500': '#6b7280',
  'gray-600': '#4b5563', 'gray-700': '#374151', 'gray-800': '#1f2937', 'gray-900': '#111827',
  'slate-100': '#f1f5f9', 'slate-200': '#e2e8f0', 'slate-400': '#94a3b8', 'slate-500': '#64748b', 'slate-700': '#334155',
  'slate-800': '#1e293b', 'slate-900': '#0f172a',
  'sky-100': '#e0f2fe', 'sky-800': '#075985', 'violet-100': '#ede9fe', 'violet-800': '#5b21b6',
};
const KEYWORDS = new Set(['transparent', 'current', 'inherit']);

// Утилита → CSS-свойство (или функция, строящая объявление)
const UTILITIES = {
  bg: 'background-color',
  text: 'color',
  border: 'border-color', 'border-t': 'border-top-color', 'border-b': 'border-bottom-color',
  'border-l': 'border-left-color', 'border-r': 'border-right-color', 'border-x': 'border-inline-color', 'border-y': 'border-block-color',
  divide: 'divide',
  ring: '--tw-ring-color', 'ring-offset': '--tw-ring-offset-color',
  outline: 'outline-color', decoration: 'text-decoration-color', placeholder: 'placeholder', caret: 'caret-color', accent: 'accent-color',
  fill: 'fill', stroke: 'stroke',
  from: '--tw-gradient-from', via: '--tw-gradient-via', to: '--tw-gradient-to',
};
const KIND = {
  bg: 'surface', from: 'surface', via: 'surface', to: 'surface', 'ring-offset': 'surface',
  text: 'ink', placeholder: 'ink', caret: 'ink', decoration: 'ink', fill: 'ink', stroke: 'ink', accent: 'accent', ring: 'accent', outline: 'accent',
};

const BREAKPOINTS = { sm: '40rem', md: '48rem', lg: '64rem', xl: '80rem', '2xl': '96rem' };
const STATES = {
  hover: ':hover', focus: ':focus', 'focus-visible': ':focus-visible', 'focus-within': ':focus-within', active: ':active',
  disabled: ':disabled', checked: ':checked', target: ':target', 'has-focus-visible': ':has(:focus-visible)', placeholder: '::placeholder', open: '[open]', 'aria-selected': '[aria-selected="true"]', 'aria-pressed': '[aria-pressed="true"]',
};
const GROUP_STATES = { 'group-hover': '.group:hover', 'group-open': '.group[open]', 'peer-checked': '.peer:checked ~', 'peer-focus-visible': '.peer:focus-visible ~' };

const UTILITY_NAMES = Object.keys(UTILITIES).sort((a, b) => b.length - a.length).join('|').replace(/-/g, '\\-');
const COLOR = `\\[#[0-9a-fA-F]{3,8}\\]|${[...Object.keys(NAMED), ...KEYWORDS].map((c) => c.replace(/-/g, '\\-')).join('|')}`;
const TOKEN = new RegExp(`(?<![\\w-])((?:[a-z0-9-]+:)*)(${UTILITY_NAMES})-(${COLOR})(?:\\/(\\d{1,3}))?(!)?(?![\\w\\[-])`, 'g');

// --- Цвет ---

function parseHex(hex) {
  let h = hex.replace('#', '');
  if (h.length === 3) h = [...h].map((c) => c + c).join('');
  return [0, 2, 4].map((i) => parseInt(h.slice(i, i + 2), 16) / 255);
}

function toHsl([r, g, b]) {
  const max = Math.max(r, g, b);
  const min = Math.min(r, g, b);
  const l = (max + min) / 2;
  if (max === min) return [0, 0, l];
  const d = max - min;
  const s = l > 0.5 ? d / (2 - max - min) : d / (max + min);
  const h = max === r ? (g - b) / d + (g < b ? 6 : 0) : max === g ? (b - r) / d + 2 : (r - g) / d + 4;
  return [h * 60, s, l];
}

const clamp = (v, lo = 0, hi = 1) => Math.min(hi, Math.max(lo, v));
const css = ([h, s, l], alpha) =>
  `hsl(${h.toFixed(0)} ${(clamp(s) * 100).toFixed(1)}% ${(clamp(l) * 100).toFixed(1)}%${alpha !== undefined ? ` / ${alpha}` : ''})`;

// Фон страницы и белые карточки — фиксированные тёмные тона (страница темнее карточек, как и в светлой теме)
const PAGE = '#f7f7f2';
const DARK_PAGE = [140, 0.08, 0.085];
const DARK_CARD = [140, 0.07, 0.125];

function darkColor(kind, hex) {
  const rgb = parseHex(hex);
  const [h, s, l] = toHsl(rgb);
  const isWhite = l > 0.985;
  if (kind === 'surface') {
    if (hex.toLowerCase() === PAGE) return DARK_PAGE;
    if (isWhite) return DARK_CARD;
    if (l >= 0.8) return [h, s * 0.45, 0.14 + (1 - l) * 0.55]; // светлые подложки: чем «плотнее» оттенок, тем светлее в тёмной теме
    if (l <= 0.3) return [h, s * 0.6, 0.24];                   // тёмные кнопки/панели — чуть светлее страницы
    return [h, s * 0.9, l * 0.92];                             // акценты (оливковые кнопки) — почти как есть
  }
  if (kind === 'border') {
    if (isWhite) return [140, 0.06, 0.2];
    if (l >= 0.7) return [h, s * 0.4, 0.17 + (1 - l) * 0.4];
    return [h, s * 0.9, Math.max(l, 0.42)];
  }
  if (kind === 'accent') return [h, s, clamp(l + 0.08)];
  // ink — текст и иконки
  if (isWhite) return [0, 0, 1];
  return [h, Math.min(s, 0.45), clamp(1 - l * 0.62, 0.55, 0.93)];
}

function kindOf(utility) {
  if (KIND[utility]) return KIND[utility];
  return 'border'; // border*, divide
}

// --- Селекторы ---

const escapeClass = (name) => name.replace(/[^a-zA-Z0-9_-]/g, (c) => `\\${c}`);

function buildRule(token) {
  const [, variantPart, utility, color, alpha, important] = token;
  const variants = variantPart ? variantPart.slice(0, -1).split(':') : [];
  const className = escapeClass(token[0]);
  let selector = `.${className}`;
  let media = null;
  let groupPrefix = '';
  for (const variant of variants) {
    if (BREAKPOINTS[variant]) media = `(min-width: ${BREAKPOINTS[variant]})`;
    else if (STATES[variant]) selector += STATES[variant];
    else if (GROUP_STATES[variant]) groupPrefix = `${GROUP_STATES[variant]} `;
    else if (variant === 'dark') return null;
    else return { skipped: token[0] };
  }

  const keyword = KEYWORDS.has(color);
  const hex = keyword ? null : color.startsWith('[') ? color.slice(1, -1) : NAMED[color];
  // Без префикса и без цвета (bg-transparent) — менять нечего
  if (keyword && variants.length === 0) return null;
  let value;
  if (keyword) {
    value = color === 'current' ? 'currentColor' : color;
  } else {
    const mapped = darkColor(kindOf(utility), hex);
    value = css(mapped, alpha ? Number(alpha) / 100 : undefined);
  }
  const bang = important ? ' !important' : '';
  const property = UTILITIES[utility];
  let declaration;
  let fullSelector = `html.dark ${groupPrefix}${selector}`;
  if (property === 'divide') {
    fullSelector += ' > :not(:last-child)';
    declaration = `border-color: ${value}${bang};`;
  } else if (property === 'placeholder') {
    fullSelector += '::placeholder';
    declaration = `color: ${value}${bang};`;
  } else {
    declaration = `${property}: ${value}${bang};`;
  }
  return { media, css: `${fullSelector} { ${declaration} }`, order: variants.length };
}

// --- Сбор классов ---

function* walk(dir) {
  for (const name of readdirSync(dir)) {
    const path = join(dir, name);
    if (statSync(path).isDirectory()) yield* walk(path);
    else if (/\.(tsx?|jsx?)$/.test(name)) yield path;
  }
}

const tokens = new Map();
for (const source of SOURCES) {
  for (const file of walk(join(ROOT, source))) {
    for (const match of readFileSync(file, 'utf8').matchAll(TOKEN)) {
      tokens.set(match[0], match);
    }
  }
}

const plain = [];
const byMedia = new Map();
const skipped = [];
for (const token of [...tokens.values()].sort((a, b) => a[0].localeCompare(b[0]))) {
  const rule = buildRule(token);
  if (!rule) continue;
  if (rule.skipped) {
    skipped.push(rule.skipped);
    continue;
  }
  if (rule.media) {
    if (!byMedia.has(rule.media)) byMedia.set(rule.media, []);
    byMedia.get(rule.media).push(rule);
  } else {
    plain.push(rule);
  }
}

// Сначала базовые классы, потом с состояниями (hover:…), потом адаптивные — как в Tailwind
plain.sort((a, b) => a.order - b.order);
const mediaOrder = Object.values(BREAKPOINTS).map((size) => `(min-width: ${size})`);
let output = `/* СГЕНЕРИРОВАНО scripts/generate-dark-theme.mjs (npm run theme:dark) — не править вручную.
   Тёмные аналоги цветовых классов Tailwind, включаются классом .dark на <html> (lib/theme.tsx). */\n\n`;
output += plain.map((rule) => rule.css).join('\n') + '\n';
for (const media of mediaOrder.filter((m) => byMedia.has(m))) {
  output += `\n@media ${media} {\n${byMedia.get(media).sort((a, b) => a.order - b.order).map((rule) => `  ${rule.css}`).join('\n')}\n}\n`;
}
writeFileSync(OUTPUT, output);
console.log(`dark-theme.css: ${plain.length + [...byMedia.values()].reduce((n, r) => n + r.length, 0)} rules`);
if (skipped.length) console.log(`skipped (unknown variant): ${[...new Set(skipped)].join(', ')}`);
