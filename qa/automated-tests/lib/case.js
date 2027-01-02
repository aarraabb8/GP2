// A test case: steps, checks, evidence. Writes qa/results/cases_<file>.json after every case.
const fs = require('fs'), path = require('path'), D = require('./driver');
const OUT = path.join(__dirname, '../../results');
module.exports = file => {
  const list = [], only = process.env.ONLY && new RegExp(process.env.ONLY), f = `${OUT}/cases_${file}.json`;
  const add = (id, meta, fn) => list.push({ id, meta, fn });
  const run = async () => {
    fs.mkdirSync(OUT, { recursive: true }); const res = fs.existsSync(f) ? JSON.parse(fs.readFileSync(f)) : {};
    for (const { id, meta, fn } of list) {
      if (only ? !only.test(id) : process.env.RESUME && res[id]) continue;
      const r = { id, ...meta, steps: [], checks: [], evidence: [], when: new Date().toISOString() }; const open = [];
      const c = {
        D, db: D.db, step: s => { r.steps.push(s); },
        open: async (role, o = {}) => { const x = await D.open(role, { cov: 'cases_' + file, ...o }); open.push(x); return x; },
        admin: async (o = {}) => { const x = await D.admin({ cov: 'cases_' + file, ...o }); open.push(x); return x; },
        close: async x => { open.splice(open.indexOf(x), 1); await x.close(!x.noSave); },
        // expected in words, the condition, what was seen
        check: (expected, ok, actual) => { r.checks.push({ expected, pass: !!ok, actual: actual === undefined ? (ok ? 'as expected' : 'not so') : String(typeof actual === 'string' ? actual : JSON.stringify(actual)).split(D.PW).join("(password)").replace(/Qa![a-z0-9]{6}7X/g, "(password)").slice(0, 400) }); return !!ok; },
        shot: async (x, n) => { r.evidence.push(await x.shot(`${file}/${id}${n ? '_' + n : ''}`)); },
        ev: s => r.evidence.push(s),
        blocked: why => { const e = Error(why); e.blocked = 1; throw e; }, cause: s => { r.cause = s; },
      };
      const t0 = Date.now();
      try {
        await Promise.race([fn(c), D.sleep((meta.max || 150) * 1000).then(() => { throw Error('the case did not end in time'); })]);
        const errs = open.flatMap(x => x.errs).concat(r.errs || []); if (errs.length) { r.errs = errs.slice(0, 4); if (!meta.errorsExpected) r.checks.push({ expected: 'no error in the console', pass: false, actual: errs[0].slice(0, 300) }); }
        r.status = !r.checks.length ? 'NOT TESTED' : r.checks.every(k => k.pass) ? 'PASS' : 'FAIL';
      } catch (e) { r.status = e.blocked ? 'BLOCKED' : 'FAIL'; r.checks.push({ expected: 'the steps can be done', pass: false, actual: e.message.slice(0, 300) }); if (!e.blocked) r.scriptError = true; }
      if (r.status !== 'PASS') for (const [i, x] of open.entries()) await x.shot(`${file}/${id}_end${i}`).then(s => r.evidence.push(s)).catch(() => {});
      for (const x of open) await Promise.race([x.close(!x.noSave), D.sleep(5000)]).catch(() => {});
      r.seconds = Math.round((Date.now() - t0) / 1000); delete r.max; res[id] = r; fs.writeFileSync(f, JSON.stringify(res, null, 1));
      console.log(r.status.padEnd(7), id, meta.title, r.seconds + 's', r.status === 'PASS' ? '' : '\n    ' + r.checks.filter(k => !k.pass).map(k => k.expected + ' -> ' + k.actual).join('\n    '));
    }
    const a = Object.values(res); console.log(file, 'total', a.length, 'pass', a.filter(r => r.status === 'PASS').length); process.exit(0);
  };
  return { add, run };
};
