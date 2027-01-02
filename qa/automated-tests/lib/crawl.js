// Explores the running app by itself: opens every screen it can reach, presses every
// control, fills every form, and writes down what really happened after each press.
// usage: node crawl.js <role|guest> <minutes> [start path JSON] [name]     (resumes from its own state file)
const D = require('./driver'), fs = require('fs');
const [role, mins, roots = '[[]]', name = role] = process.argv.slice(2); const END = Date.now() + mins * 6e4;
const dir = D.WORK + '/results'; fs.mkdirSync(dir, { recursive: true }); const file = `${dir}/crawl_${name}.json`;
const st = fs.existsSync(file) ? JSON.parse(fs.readFileSync(file)) : { q: JSON.parse(roots).map(path => ({ path })), seen: {}, rows: [], shots: 0 };
const save = () => fs.writeFileSync(file, JSON.stringify(st));
const SKIP = /^(Sign out|Log out|Delete (my )?account)\b|^(العربية|English) |^تسجيل الخروج/i, CTRL = /^(button|tab|checkbox|switch|radio|menuitem)$/;
const MAXD = +process.env.DEPTH || 7;
const value = f => { const l = f.l.toLowerCase(); if (/e-?mail/.test(l)) return 'qa.form@jordanside.test'; if (/phone|whatsapp|mobile|هاتف/.test(l)) return '0790000000'; if (/password/.test(l)) return D.PW; if (/link|url|http/.test(l)) return 'https://example.test/qa'; if (/search|find|ابحث/.test(l)) return 'Petra'; if (/price|jod|fee|budget|amount|سعر/.test(l)) return '12'; if (/seat|people|capacity|number|how many|hours|year|age|max|\bkm\b|distance|days/.test(l)) return '5'; if (/code/.test(l)) return 'ABC234'; if (/time/.test(l)) return '10:00'; return 'QA test text for this field'; };
(async () => {
  const x = await D.open(role === 'guest' ? 'guest_' + name : role, { cov: 'crawl_' + name, tag: '_crawl', fresh: role === 'guest' || !fs.existsSync(`${D.LAB}/state_${role}_crawl.json`) });
  if (role !== 'guest') for (let i = 0; i < 20; i++) { const n = await x.nodes(); if (n.some(a => D.NAV.test(a.l))) break; if (n.some(a => /^Sign in or/.test(a.l))) { await x.login(role); await x.save(); break; } await x.w(300); }
  const guestIn = async () => { const g = await x.find(/^(Start exploring|Explore as a guest|Continue as (a )?guest|Browse as)/i); if (g.length) await x.tap(g[0].l); if (process.env.DEMO_ROLE) { const d = await x.find(new RegExp('^' + process.env.DEMO_ROLE + ' \\|')); if (d.length) { await x.tap(d[0].l, { wait: 4000 }); await x.w(600); } } };
  const title = n => { const h = n.filter(a => a.l && !D.BACK.test(a.l) && !D.NAV.test(a.l) && a.y > 0 && a.y < 190 && !/^(=|Menu|Close)/.test(a.l)).sort((a, b) => a.t - b.t)[0]; return h ? h.l.slice(0, 70) : '?'; };
  const step = async s => { if (s.fill) { const f = await x.fields(); for (const g of f) if (!g.dis) await x.fill(g.i, value(g)); await x.settle(); return true; } return (await x.tap(s.l, { tries: 12 })) === true; };
  const ready = async () => { for (let i = 0; i < 25; i++) { const n = await x.nodes(); if (n.some(a => D.NAV.test(a.l)) || n.some(a => /^(Sign in|Create account|Start exploring|Explore as|Who do you want)/.test(a.l))) return; await x.w(400); } };
  const go = async path => { await x.reload(); await ready(); await guestIn(); for (const s of path) if (!(await step(s))) return false; return true; };
  const rec = r => { st.rows.push({ t: new Date().toISOString().slice(0, 19), ...r }); };
  let started = false;
  while (st.q.length && Date.now() < END - 12000) {
    const job = st.q[0];
    if (!(await go(job.path))) { rec({ at: '(path)', b: job.path.map(s => s.l || '[fill form]').join(' > '), r: 'PATH NOT FOUND' }); st.q.shift(); save(); continue; }
    if (!job.btns) {
      const labs = []; const T = job.T = title(await x.nodes()); let hasField = false, unl = 0;
      for (let i = 0; i < 14; i++) { const n = await x.nodes(); for (const a of n) { if (/input|textarea/.test(a.role)) hasField = true; if (a.role === 'button' && !a.l && a.w > 8) unl++; if (CTRL.test(a.role) && a.l && !D.NAV.test(a.l) && !D.BACK.test(a.l) && !labs.some(z => z.l === a.l)) labs.push({ l: a.l, dis: a.dis }); } const s = x.sig(n); await x.scroll(x.H * .6); if (x.sig(await x.nodes()) === s) break; }
      const key = T.replace(/\d+/g, '#') + '|' + labs.map(l => l.l.replace(/\d+/g, '#').slice(0, 22)).sort().slice(0, 12).join('|') + (job.path.some(s => s.fill) ? '|f' : '');
      if (st.seen[key]) { st.q.shift(); save(); continue; } st.seen[key] = 1; job.shot = await x.shot(`crawl/${name}/${String(++st.shots).padStart(3, '0')}`);
      if (unl) rec({ at: T, b: `${unl} button(s) without a label`, r: 'UNLABELLED', shot: job.shot });
      const shape = {}; job.btns = labs.filter(l => { if (labs.length < 16) return true; const q = l.l.length > 34 || l.l.includes(' | ') || /^\d/.test(l.l) ? 'row' + l.l.replace(/[^|·,]/g, '').slice(0, 4) + (/^\d/.test(l.l) ? '#' : '') : l.l; shape[q] = (shape[q] || 0) + 1; return shape[q] <= 3; });
      if (hasField && !job.path.some(s => s.fill)) st.q.splice(1, 0, { path: [...job.path, { fill: 1 }] }); job.n = 0; save(); await go(job.path);
    }
    const base = x.sig(await x.nodes()); let dirty = false;
    while (job.btns.length && Date.now() < END - 9000) {
      const b = job.btns.shift(); if (SKIP.test(b.l)) { rec({ at: job.T, b: b.l.slice(0, 80), r: 'left for its own test' }); continue; }
      if (b.dis) { rec({ at: job.T, b: b.l.slice(0, 100), r: 'disabled', shot: job.shot }); continue; }
      if (dirty) { if (!(await go(job.path))) break; dirty = false; }
      const h0 = x.hits.length, e0 = x.errs.length, n0 = x.net.length, b0 = new Set(x.built); x.ext.length = 0;
      let before = x.sig(await x.nodes()); let p = await x.tap(b.l, { tries: 10 }); if (p === false) { await go(job.path); before = x.sig(await x.nodes()); p = await x.tap(b.l, { tries: 12 }); }
      const n1 = await x.nodes(), T1 = title(n1), after = x.sig(n1), hits = [...new Set(x.hits.slice(h0))], errs = x.errs.slice(e0), net = [...new Set(x.net.slice(n0))], fresh = [...x.built].filter(c => !b0.has(c) && /(Screen|Page|View|Workspace|Sheet|Dialog)$/.test(c));
      let r = p === false ? 'NOT FOUND AGAIN' : p === 'disabled' ? 'disabled' : x.ext.length ? 'opens ' + x.ext[0].slice(0, 90) : T1 !== job.T ? 'goes to: ' + T1 : after !== before ? 'screen changed' : net.length ? 'server call only' : 'NO VISIBLE CHANGE';
      const row = { at: job.T, b: b.l.slice(0, 100), r, hits, net: net.slice(0, 8), shot: job.shot }; if (fresh.length) row.screens = fresh; if (errs.length) row.errs = errs.slice(0, 3); if (/NO VISIBLE|NOT FOUND/.test(r) || errs.length || net.some(z => / (4|5)\d\d$/.test(z))) row.after = await x.shot(`crawl/${name}/p${st.rows.length}`); rec(row);
      if (p === true && after !== before) {
        const dlg = n1.some(a => /dialog|alertdialog/.test(a.role)); if ((T1 !== job.T || fresh.length || dlg || n1.filter(a => CTRL.test(a.role)).length !== 0) && job.path.length < MAXD && (T1 !== job.T || dlg || fresh.length)) { const nk = T1 + '|' + n1.filter(a => CTRL.test(a.role)).map(a => a.l.replace(/\d+/g, '#').slice(0, 22)).sort().slice(0, 12).join('|'); st.pend = st.pend || {}; if (!st.pend[nk]) { st.pend[nk] = 1; st.q.push({ path: [...job.path, { l: b.l }] }); } }
        if (T1 !== job.T || dlg) { await x.back(); if (title(await x.nodes()) !== job.T) dirty = true; } else if (job.path.some(s => s.fill)) dirty = true;
      }
      if (++job.n % 6 === 0) save();
    }
    if (!job.btns.length) st.q.shift(); save();
  }
  save(); await x.close(role !== 'guest').catch(() => {});
  const c = k => st.rows.filter(r => r.r.startsWith(k)).length; console.log(`${name}: screens ${Object.keys(st.seen).length}, left ${st.q.length}, rows ${st.rows.length}, controls hit ${new Set(st.rows.flatMap(r => r.hits || [])).size}, no change ${c('NO VIS')}, not found ${c('NOT')}, path lost ${c('PATH')}, with errors ${st.rows.filter(r => r.errs).length}`); process.exit(0);
})().catch(e => { save(); console.log(name, 'STOPPED', e.message.slice(0, 300)); process.exit(1); });
