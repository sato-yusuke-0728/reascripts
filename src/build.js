// Validates progressions.json and generates the Lua data table.
// Music logic here mirrors ProgressionAudition.lua exactly.
const fs = require('fs');
const path = require('path');

const dir = __dirname;
const data = JSON.parse(fs.readFileSync(path.join(dir, 'progressions.json'), 'utf8'));

const SCALE = { major: [0, 2, 4, 5, 7, 9, 11], minor: [0, 2, 3, 5, 7, 8, 10] };
const SUFFIX = {
  '': [0, 4, 7], 'm': [0, 3, 7], '5': [0, 7, 12],
  '6': [0, 4, 7, 9], 'm6': [0, 3, 7, 9],
  '7': [0, 4, 7, 10], '△7': [0, 4, 7, 11], 'm7': [0, 3, 7, 10], 'm△7': [0, 3, 7, 11],
  '9': [0, 4, 7, 10, 14], 'm9': [0, 3, 7, 10, 14], '△9': [0, 4, 7, 11, 14],
  'add9': [0, 4, 7, 14], 'madd9': [0, 3, 7, 14],
  'sus4': [0, 5, 7], 'sus2': [0, 2, 7], '7sus4': [0, 5, 7, 10],
  'dim': [0, 3, 6], 'dim7': [0, 3, 6, 9], 'ø7': [0, 3, 6, 10],
  'aug': [0, 4, 8], 'aug7': [0, 4, 8, 10],
};

let errors = [];
let chordCount = 0;
const cats = {}, moods = {}, uses = {};
const seenNames = new Set();

data.forEach((p, i) => {
  const tag = `#${i} ${p.name || '(no name)'}`;
  if (!p.name) errors.push(`${tag}: missing name`);
  if (seenNames.has(p.name)) errors.push(`${tag}: duplicate name`);
  seenNames.add(p.name);
  if (!p.cat) errors.push(`${tag}: missing cat`);
  if (!Array.isArray(p.mood) || p.mood.length === 0) errors.push(`${tag}: mood empty`);
  if (!Array.isArray(p.use) || p.use.length === 0) errors.push(`${tag}: use empty`);
  if (!p.major && !p.minor) errors.push(`${tag}: neither major nor minor`);
  cats[p.cat] = (cats[p.cat] || 0) + 1;
  (p.mood || []).forEach(m => moods[m] = (moods[m] || 0) + 1);
  (p.use || []).forEach(u => uses[u] = (uses[u] || 0) + 1);

  for (const type of ['major', 'minor']) {
    const prog = p[type];
    if (!prog) continue;
    if (!Array.isArray(prog) || prog.length < 2 || prog.length > 16)
      errors.push(`${tag}: ${type} length ${prog && prog.length} out of 2..16`);
    prog.forEach((ch, ci) => {
      chordCount++;
      const [deg, suf, off = 0] = ch;
      if (!(deg >= 0 && deg <= 6)) errors.push(`${tag}: ${type}[${ci}] degree ${deg}`);
      if (!(suf in SUFFIX)) errors.push(`${tag}: ${type}[${ci}] unknown suffix "${suf}"`);
      if (off < -2 || off > 2) errors.push(`${tag}: ${type}[${ci}] offset ${off}`);
      const w = ch[3] === undefined ? 1 : ch[3];
      if (!(w >= 0.5 && w <= 4 && (w * 2) % 1 === 0)) errors.push(`${tag}: ${type}[${ci}] weight ${w}`);
      // transpose check for all 12 roots
      for (let root = 0; root < 12; root++) {
        const pc = (((root + SCALE[type][deg] + off) % 12) + 12) % 12;
        let rn = 48 + pc; while (rn < 55) rn += 12;
        const notes = SUFFIX[suf].map(iv => rn + iv);
        const bass = rn - 12;
        if (bass < 21 || notes[notes.length - 1] > 108)
          errors.push(`${tag}: ${type}[${ci}] root=${root} note range ${bass}..${notes[notes.length - 1]}`);
      }
    });
  }
});

console.log(`progressions: ${data.length}`);
console.log(`chord slots total: ${chordCount}`);
console.log('categories:', cats);
console.log('moods:', moods);
console.log('uses:', uses);
if (errors.length) { console.error('ERRORS:\n' + errors.join('\n')); process.exit(1); }
console.log('validation: ALL OK');

// ---- generate Lua data table ----
function luaStr(s) { return '"' + s.replace(/\\/g, '\\\\').replace(/"/g, '\\"') + '"'; }
function luaChords(arr) {
  return '{' + arr.map(ch => {
    const [d, s, o = 0, w = 1] = ch;
    if (w !== 1) return `{${d},${luaStr(s)},${o},${w}}`;
    return o !== 0 ? `{${d},${luaStr(s)},${o}}` : `{${d},${luaStr(s)}}`;
  }).join(',') + '}';
}
let out = '-- ==== progression library (generated from progressions.json) ====\nlocal PROGRESSIONS = {\n';
for (const p of data) {
  out += '  { name = ' + luaStr(p.name) + ', cat = ' + luaStr(p.cat)
    + ', mood = {' + p.mood.map(luaStr).join(',') + '}'
    + ', use = {' + p.use.map(luaStr).join(',') + '}'
    + ', desc = ' + luaStr(p.desc || '');
  if (p.major) out += ', major = ' + luaChords(p.major);
  if (p.minor) out += ', minor = ' + luaChords(p.minor);
  out += ' },\n';
}
out += '}\n';
// filter vocabularies in a fixed, friendly order
const catOrder = Object.keys(cats);
const moodOrder = ['明るい','切ない','壮大','疾走感','浮遊感','ダーク','緊張感','ノスタルジック','クール','甘い','力強い','神秘的'].filter(m => moods[m]);
const useOrder = ['イントロ','Aメロ','サビ前','サビ','間奏','アウトロ','ループ全体'].filter(u => uses[u]);
out += 'local CATS = {' + catOrder.map(luaStr).join(',') + '}\n';
out += 'local MOODS = {' + moodOrder.map(luaStr).join(',') + '}\n';
out += 'local USES = {' + useOrder.map(luaStr).join(',') + '}\n';
fs.writeFileSync(path.join(dir, 'progressions_data.lua'), out);
console.log('wrote progressions_data.lua (' + out.length + ' bytes)');

// ---- assemble the final script from the template ----
const template = fs.readFileSync(path.join(dir, 'script_template.lua'), 'utf8');
if (!template.includes('--__DATA_TABLE__')) { console.error('template marker missing'); process.exit(1); }
const finalLua = template.replace('--__DATA_TABLE__', out);
const outPath = path.join(dir, '..', 'ProgressionAudition.lua');
fs.writeFileSync(outPath, finalLua);
console.log('wrote ' + outPath + ' (' + finalLua.length + ' bytes)');
