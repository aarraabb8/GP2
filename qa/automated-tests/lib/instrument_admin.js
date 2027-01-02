// The same idea as instrument.js for the admin site (React). usage: node instrument_admin.js <copy of admin_web> <map.json>
const fs = require('fs'); process.chdir(process.argv[2]); const map = [];
const walk = d => fs.readdirSync(d).flatMap(f => { const p = d + '/' + f; return fs.statSync(p).isDirectory() ? walk(p) : [p]; });
for (const f of walk('src').filter(f => f.endsWith('.tsx'))) {
  const s = fs.readFileSync(f, 'utf8').replace(/\r/g, ''); let out = '', i = 0, m; const re = /\b(onClick|onSubmit|onChange)=\{/g;
  while ((m = re.exec(s))) { let d = 1, j = m.index + m[0].length, q = ''; const st = j; for (; j < s.length && d; j++) { const c = s[j]; if (q) { if (c === '\\') j++; else if (c === q) q = ''; continue; } if (c === '"' || c === "'") q = c; if (c === '{') d++; if (c === '}') d--; }
    const ex = s.slice(st, j - 1), line = s.slice(0, m.index).split('\n').length, id = f.slice(4) + ':' + line + ':' + m[1]; const lab = (/t\('([^']+)'/.exec(s.slice(j, j + 300)) || /t\('([^']+)'/.exec(s.slice(Math.max(0, m.index - 200), m.index)) || [])[1] || '';
    map.push({ id, label: lab, internal: /stopPropagation\(\)$/.test(ex.trim()) }); out += s.slice(i, st) + `(window as any).qaWrap('${id}', ${ex})`; i = j - 1; }
  fs.writeFileSync(f, out + s.slice(i));
}
let h = fs.readFileSync('index.html', 'utf8'); if (!h.includes('qaWrap')) h = h.replace('<head>', '<head><script>window.qaWrap=(id,f)=>{if(typeof f!=="function")return f;const s=window.__qs=window.__qs||new Set();if(!s.has(id)){s.add(id);console.log("QA|S|"+id)}return(...a)=>{console.log("QA|H|"+id);return f(...a)}}</script>'); fs.writeFileSync('index.html', h);
fs.writeFileSync(process.argv[3], JSON.stringify(map)); console.log('admin handlers', map.length);
