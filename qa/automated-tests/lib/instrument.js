// Instruments a COPY of the Flutter source so that every control reports when it
// is on screen (S) and when it is used (H), and every screen when it is built (B).
// The app source in the repository is never touched.
// usage: node instrument.js <pristine lib> <output lib> <map.json> [exclude.json]
const fs = require('fs'), path = require('path');
const [src, out, mapFile, exFile] = process.argv.slice(2);
const exclude = exFile && fs.existsSync(exFile) ? JSON.parse(fs.readFileSync(exFile, 'utf8')) : {};
const pkg = fs.readFileSync(path.join(src, '../pubspec.yaml'), 'utf8').match(/^name:\s*(\w+)/m)[1];
const walk = d => fs.readdirSync(d).flatMap(f => { const p = path.join(d, f); return fs.statSync(p).isDirectory() ? walk(p) : [p]; });
// Mask strings and comments with same-length filler so that scanning is safe.
function mask(s) {
  const a = s.split(''); let i = 0; const blank = (f, t) => { for (let k = f; k < t; k++) if (a[k] !== '\n') a[k] = '\x01'; };
  function str(i) { // returns the end of the string that starts at i
    let raw = s[i - 1] === 'r' && !/\w/.test(s[i - 2] || ' '); const q = s.startsWith(s[i].repeat(3), i) ? s[i].repeat(3) : s[i]; let j = i + q.length, from = i;
    while (j < s.length) {
      if (!raw && s[j] === '\\') { j += 2; continue; }
      if (!raw && s[j] === '$' && s[j + 1] === '{') { let d = 1; j += 2; while (d && j < s.length) { if (s[j] === "'" || s[j] === '"') { j = str(j); continue; } if (s[j] === '{') d++; if (s[j] === '}') d--; j++; } continue; }
      if (s.startsWith(q, j)) { j += q.length; break; } j++;
    }
    blank(from, j); return j;
  }
  while (i < s.length) {
    if (s.startsWith('//', i)) { let e = s.indexOf('\n', i); if (e < 0) e = s.length; blank(i, e); i = e; }
    else if (s.startsWith('/*', i)) { let e = s.indexOf('*/', i) + 2; blank(i, e); i = e; }
    else if (s[i] === "'" || s[i] === '"') i = str(i); else i++;
  }
  return a.join('');
}
const open = '([{', close = ')]}';
// End of an expression: first , ; or closing bracket (or the : of an outer ternary) at depth 0.
function end(m, i, stopColon) { let d = 0, q = 0; for (; i < m.length; i++) { const c = m[i]; if (open.includes(c)) d++; else if (close.includes(c)) { if (!d) return i; d--; } else if (!d) { if (c === ',' || c === ';') return i; if (c === '?') { if (/[.?\[]/.test(m[i + 1])) { if (m[i + 1] === '?') i++; } else q++; } if (c === ':' ) { if (!q) { if (stopColon) return i; } else q--; } } } return i; }
function label(s, m, at, e) { const near = s.slice(Math.max(0, at - 700), at), inside = s.slice(at, e), after = s.slice(e, e + 500); const re = /(?:tr|_t|t)\(\s*(['"])((?:\\.|(?!\1).)*)\1/; const g = re.exec(after.split(/\n\s*\bon[A-Z]\w*:/)[0]); const b = [...near.matchAll(new RegExp(re, 'g'))].pop(); const tt = /(?:tooltip|label|title):\s*(?:\w+\.)?(?:context\.)?(?:tr\()?\s*(['"])((?:\\.|(?!\1).)*)\1/.exec(after); return (g?.[2] || tt?.[2] || b?.[2] || '').slice(0, 70); }
const map = { controls: [], screens: [] };
fs.rmSync(out, { recursive: true, force: true });
for (const f of walk(src)) {
  const rel = path.relative(src, f).replace(/\\/g, '/'), to = path.join(out, rel); fs.mkdirSync(path.dirname(to), { recursive: true });
  if (!f.endsWith('.dart') || /\.g\.dart$/.test(f)) { fs.copyFileSync(f, to); continue; }
  const s = fs.readFileSync(f, 'utf8').replace(/\r\n/g, '\n'), m = mask(s), ins = []; // ins: [position, text, order]
  const line = i => s.slice(0, i).split('\n').length;
  const classes = [...m.matchAll(/^(?:abstract |final |sealed |base )*class (\w+)(?:<[^>{]*>)?(?: extends (\w+)(?:<(\w+)>)?)?/gm)].map(c => ({ at: c.index, name: c[2] === 'State' && c[3] ? c[3] : c[1] }));
  const cls = i => classes.filter(c => c.at < i).pop()?.name || '';
  const wrapClosure = (from, to2, id, key) => { // a literal closure inside [from,to2)
    const re = /\)\s*(async\s*)?(=>|\{)/g; re.lastIndex = from; let d = 0, k = from, c;
    while ((c = re.exec(m)) && c.index < to2) { // closure at depth 0 of the expression
      d = 0; for (k = from; k < c.index + 1; k++) { if (open.includes(m[k])) d++; if (close.includes(m[k])) d--; } if (d) continue;
      const b = c.index + c[0].length;
      if (c[2] === '{') ins.push([b, ` qaHit('${id}');`, 1]);
      else { const e = end(m, b, true); ins.push([b, ` qaRun('${id}', () ${c[1] || ''}=>`, 1]); ins.push([Math.min(e, to2), ')', -1]); }
      return true;
    } return false; };
  for (const c of m.matchAll(/\b(on[A-Z]\w*):\s*/g)) {
    const at = c.index + c[0].length, e = end(m, at, false), ex = s.slice(at, e).trim(); const before = m.slice(0, c.index).trimEnd().slice(-1);
    if (!/[,(]/.test(before) || !ex || ex === "null" || /^(true|false)$|[cC]olor|^c\.\w+$/.test(ex) || !/^on(Pressed|Tap|Changed|Action|Selected|Submitted|Select|SelectionChanged|DestinationSelected|Back|Retry|Primary|Secondary|Open|Refresh|LongPress|ChangeEnd|Accept|Dismissed|Download|Remove|Requests|ShowAll|ShowList|Plan|Photo|New|MapTap|Locate|SignIn|SeeInPlan|Pause|Profile|Find|Filter|EditingComplete|Close|Restored|DoubleTap|TapUp|TapDown|HorizontalDragEnd|VerticalDragEnd)$/.test(c[1])) continue;
    const L = line(c.index), id = `${rel}:${L}:${c[1]}`; const pass = /^(widget\.)?on[A-Z]\w*!?$/.test(ex) || /^(widget\.)?(onTap|onPressed|onChanged|onAction|onRetry|action|tap)$/.test(ex);
    if (/\bconst\s+[A-Z][\w.]*\((?:[^()]|\([^()]*\))*$/.test(m.slice(Math.max(0, c.index - 400), c.index))) continue;
    const rec = { id, file: rel, line: L, cls: cls(c.index), on: c[1], label: label(s, m, at, e), kind: pass ? 'passthrough' : 'control', track: 'full' };
    map.controls.push(rec); const X = exclude[id] || 0; if (X >= 6) { rec.track = 'none'; continue; }
    ins.push([at, `qaShown('${id}', `, 0]); ins.push([e, ')', 0]);
    if (X >= 5 || pass) { rec.track = 'shown'; continue; }
    if (!wrapClosure(at, e, id)) {
      const t = /^(?:(.*?[?]\s*null\s*:\s*))?(\w[\w.]*)$/s.exec(ex) || /^(.*?[?]\s*)(\w[\w.]*)\s*:\s*null$/s.exec(ex);
      if (t && t[2] !== 'null') { const p = at + s.slice(at, e).indexOf(ex) + (t[1] || '').length; const w = (/Changed|Selected|Submitted|Select$/.test(c[1]) ? ['qaOne', 'qaOneN', 'qaVoid', 'qaVoidN', 'qaFut'] : ['qaVoid', 'qaVoidN', 'qaFut', 'qaOne', 'qaOneN'])[X]; rec.tear = true; ins.push([p, `${w}('${id}', `, 1]); ins.push([p + t[2].length, ')', -1]); } else rec.track = 'shown';
    }
  }
  for (const c of m.matchAll(/Widget build\(\s*BuildContext \w+\s*\)\s*(\{|=>)/g)) { const n = cls(c.index), id = `${rel}:${line(c.index)}:build`; map.screens.push({ id, file: rel, line: line(c.index), cls: n }); if (exclude[id]) continue; const b = c.index + c[0].length; if (c[1] === '{') ins.push([b, ` qaBuilt('${n}');`, 1]); else { const e = end(m, b, false); ins.push([b, ` qaBuild('${n}', () =>`, 1]); ins.push([e, ')', -1]); } }
  let r = s; if (ins.length && !/^part of/m.test(m)) {
    ins.map((x, i) => [...x, i]).sort((a, b) => b[0] - a[0] || b[2] - a[2] || b[3] - a[3]).forEach(x => { r = r.slice(0, x[0]) + x[1] + r.slice(x[0]); });
    const im = /^import .*?;/ms.exec(mask(r)); const p = im ? im.index : 0; r = r.slice(0, p) + `import 'package:${pkg}/qa_probe.dart'; ` + r.slice(p);
  } else if (ins.length) { map.controls.filter(x => x.file === rel).forEach(x => x.track = 'none'); r = s; }
  fs.writeFileSync(to, r);
}
fs.writeFileSync(path.join(out, 'qa_probe.dart'), `// Generated by qa/automated-tests/lib/instrument.js. Only in the QA copy.
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
final Set<String> _seen = {};
void _once(String k) { if (_seen.add(k)) debugPrintSynchronously('QA|\$k'); }
F qaShown<F>(String id, F f) { if (f != null) _once('S|\$id'); return f; }
void qaHit(String id) => debugPrintSynchronously('QA|H|\$id');
T qaRun<T>(String id, T Function() f) { qaHit(id); return f(); }
VoidCallback? qaVoid(String id, VoidCallback? f) => f == null ? null : () { qaHit(id); f(); };
void Function(T)? qaOne<T>(String id, void Function(T)? f) => f == null ? null : (T v) { qaHit(id); f(v); };
VoidCallback qaVoidN(String id, VoidCallback f) => () { qaHit(id); f(); };
void Function(T) qaOneN<T>(String id, void Function(T) f) => (T v) { qaHit(id); f(v); };
Future<void> Function() qaFut(String id, Future<void> Function() f) => () { qaHit(id); return f(); };
void qaBuilt(String n) => _once('B|\$n');
Widget qaBuild(String n, Widget Function() f) { _once('B|\$n'); return f(); }
`);
fs.writeFileSync(mapFile, JSON.stringify(map));
const c = map.controls, n = k => c.filter(k).length;
console.log(`controls ${n(x => x.kind === 'control')} (full ${n(x => x.kind === 'control' && x.track === 'full')}, shown only ${n(x => x.kind === 'control' && x.track === 'shown')}, none ${n(x => x.kind === 'control' && x.track === 'none')}), passthrough ${n(x => x.kind === 'passthrough')}, widgets with build ${new Set(map.screens.map(x => x.cls)).size}`);
