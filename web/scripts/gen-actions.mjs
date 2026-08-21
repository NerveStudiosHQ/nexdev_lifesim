/**
 * Generates src/types/actions.ts from shared/nui_actions.lua.
 *
 * The action names cross a language boundary, so keeping two hand written lists
 * in sync is a bug waiting to happen. Run `npm run gen:actions` after editing
 * the Lua file.
 */

import { readFileSync, writeFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const luaPath = resolve(here, '../../shared/nui_actions.lua');
const outPath = resolve(here, '../src/types/actions.ts');

const lua = readFileSync(luaPath, 'utf8');

/** Pulls `KEY = 'value',` pairs out of one `LifeSim.<table> = { ... }` block. */
function parseTable(name) {
  const block = new RegExp(`LifeSim\\.${name}\\s*=\\s*\\{([\\s\\S]*?)\\n\\}`).exec(lua);

  if (!block) {
    throw new Error(`could not find LifeSim.${name} in ${luaPath}`);
  }

  const entries = [];
  const pattern = /([A-Z0-9_]+)\s*=\s*'([^']+)'/g;

  let match;
  while ((match = pattern.exec(block[1])) !== null) {
    entries.push([match[1], match[2]]);
  }

  if (entries.length === 0) {
    throw new Error(`LifeSim.${name} has no entries`);
  }

  return entries;
}

function render(name, entries) {
  const body = entries.map(([key, value]) => `  ${key}: '${value}',`).join('\n');

  return `export const ${name} = {\n${body}\n} as const;`;
}

const out = `/**
 * Generated from shared/nui_actions.lua by \`npm run gen:actions\`.
 * Do not edit by hand.
 */

/** Lua -> React. */
${render('NuiOut', parseTable('NuiOut'))}

/** React -> Lua. */
${render('NuiIn', parseTable('NuiIn'))}

export type NuiOutAction = (typeof NuiOut)[keyof typeof NuiOut];
export type NuiInAction = (typeof NuiIn)[keyof typeof NuiIn];
`;

writeFileSync(outPath, out, 'utf8');

console.log(`wrote ${outPath}`);
