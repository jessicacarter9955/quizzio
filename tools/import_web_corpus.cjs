// Convert the exact GitHub Pages vocabulary snapshot into Flutter's schema.
const fs = require('node:fs');
const vm = require('node:vm');
const cp = require('node:child_process');
const root = 'assets/data/quizlab_terms.json';
const old = JSON.parse(fs.readFileSync(root,'utf8'));
const context = {window:{}};
vm.runInNewContext(cp.execFileSync('unzip',['-p','corpus-source/web-mobile-payload.zip','data.js'],{encoding:'utf8',maxBuffer:32*1024*1024}), context,{timeout:10000});
const source = context.window.QUIZLAB_DATA;
if (!Array.isArray(source) || !source.length) throw Error('Missing published corpus');
const aliases = {ru_it:'ru-latn',zh_it:'zh-latn',ja_it:'ja-latn',ko_it:'ko-latn'};
const lang = x => aliases[x] || x;
const rows = source.map(t => ({
  id:'web:'+String(t.id), category:String(t.c || 'General'), subtopic:String(t.s || 'General'),
  kind:t.k === 'phrase' ? 'phrase' : 'word',
  translations:Object.fromEntries(Object.entries(t.t || {}).filter(([,v])=>typeof v==='string' && v.trim()).map(([k,v])=>[lang(k),v.trim()]))
})).filter(t=>Object.keys(t.translations).length>=2);
if (!rows.length || !rows.some(t=>t.kind==='phrase')) throw Error('Invalid web vocabulary or phrases');
const norm = v=>v.normalize('NFC').trim().toLowerCase();
const matrix = {};
for(const row of rows) {
  const codes=Object.keys(row.translations);
  for(const a of codes) for(const b of codes) if(a!==b) {
    const key=a+'>'+b;
    matrix[key] ||= {};
    const cat=row.category;
    matrix[key][cat] ||= new Set();
    matrix[key][cat].add(JSON.stringify([row.kind,norm(row.translations[a]),norm(row.translations[b])]));
  }
}
const merged = [...rows,...old.terms];
const seen = new Set();
const terms = merged.filter(t=>{
  const key=JSON.stringify([t.kind,t.category,t.subtopic,Object.entries(t.translations).sort()]);
  if(seen.has(key)) return false; seen.add(key); return true;
});
for (const row of rows) {
  if (!terms.includes(row)) {
    const same=terms.some(t=>t.kind===row.kind && t.category===row.category && t.subtopic===row.subtopic &&
      JSON.stringify(Object.entries(t.translations).sort())===JSON.stringify(Object.entries(row.translations).sort()));
    if(!same)throw Error('Missing web row '+row.id);
  }
}
fs.writeFileSync(root,JSON.stringify({version:3,source:'Published Quiz Lab web + legacy verified native rows',terms}));
const coverage=Object.fromEntries(Object.entries(matrix).map(([pair,cats])=>[pair,Object.fromEntries(Object.entries(cats).map(([c,set])=>[c,set.size]))]));
fs.mkdirSync('dist',{recursive:true});
fs.writeFileSync('dist/web-corpus-coverage.json',JSON.stringify({webRows:rows.length,phrases:rows.filter(t=>t.kind==='phrase').length,combinedRows:terms.length,pairs:coverage},null,2));
console.log('Web rows:',rows.length,'phrases:',rows.filter(t=>t.kind==='phrase').length,'directional pairs:',Object.keys(matrix).length,'combined:',terms.length);
