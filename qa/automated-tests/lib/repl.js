// Keeps browser sessions open and runs pieces of code in them. For exploring by hand.
// start: node repl.js   use: curl --data-binary @- localhost:8850/<role>   (the role is opened at first use; "admin" is the admin site)
const D = require('./driver'), http = require('http'); const S = {}; const last = {};
http.createServer((q, r) => { let b = ''; q.on('data', d => b += d); q.on('end', async () => { const role = decodeURIComponent(q.url.slice(1)); const out = []; const log = (...a) => out.push(a.map(z => typeof z === 'string' ? z : JSON.stringify(z)).join(' '));
  try { if (b.trim() === 'close') { await S[role]?.close(); delete S[role]; r.end('closed'); return; }
    if (!S[role]) { S[role] = role === 'admin' ? await D.admin({ cov: 'repl' }) : await D.open(role, { cov: 'repl', fresh: !require('fs').existsSync(`${D.LAB}/state_${role}.json`) || role === 'guest' }); if (role !== 'admin' && role !== 'guest' && (await S[role].find(/^(Sign in|Log in)/)).length) { await S[role].login(role); await S[role].save(); } }
    const x = S[role], h = x.hits.length, e = x.errs.length, n = x.net.length; x.ext.length = 0;
    const f = Object.getPrototypeOf(async () => {}).constructor('x', 'D', 'log', 'db', b); const v = await Promise.race([f(x, D, log, D.db), D.sleep(75000).then(() => 'TIME')]); if (v !== undefined) log(v);
    if (role !== 'admin') log('SCREEN ' + (await x.text()).slice(0, 1500)); if (x.hits.length > h) log('HITS ' + [...new Set(x.hits.slice(h))].map(z => z.replace(/^features\//, '')).join(' ')); if (x.errs.length > e) log('ERRS ' + x.errs.slice(e).join('\n')); if (x.net.length > n) log('NET ' + [...new Set(x.net.slice(n))].join(', ')); if (x.ext.length) log('EXT ' + x.ext.join());
  } catch (er) { log('EXC ' + er.message.slice(0, 400)); } r.end(out.join('\n') + '\n'); }); }).listen(8850, '127.0.0.1');
