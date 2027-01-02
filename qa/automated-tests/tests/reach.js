// Opens, one by one, screens that the crawl did not reach. usage: node reach.js   ONLY=name node reach.js
// Each row: screen class, build (app or demo), role, labels to press in order.
const F = require('../lib/flows'), D = require('../lib/driver'), fs = require('fs'), path = require('path');
const APP = process.env.QA_URL || 'http://127.0.0.1:8835/', DEMO = 'http://127.0.0.1:8838/'; const f = path.join(__dirname, '../../results/reach.json');
const R = [
  ['LiveGuideScreen', 'app', 'guest', ['Home', /^Locals/, /\| .*(Arabic|English)/]],
  ['ConversationsScreen', 'app', 'tourist', ['Home', /^Notifications/, /message/i]],
  ['KnowledgeScreen', 'app', 'guest', ['Planner', /trip assistant/i, { fill: 'Tell me about Jerash' }, /^Send/, /^(About|Jerash|Details|Open)/]],
  ['MapScreen', 'app', 'guest', ['Home', /^Filters/, /^(Show|Apply|See)/, /map/i]],
  ['GalleryScreen', 'app', 'guest', ['Home', /^Filters/, /^(Show|Apply|See)/, /Petra/, /(photo|gallery)/i]],
  ['LocationCheckInScreen', 'app', 'tourist', ['Stamps', /^Amman,/, /^Roman Theatre/, /check in/i, /location/i]],
  ['PointSheet', 'app', 'tourist', ['Stamps', /(Find|map|camera|photo)/i, /(Treasury|Roman|Citadel)/]],
  ['LocalsScreen', 'demo', 'Tourist', [/^(Locals|Meet|Guides)/]],
  ['GuideDetailsScreen', 'demo', 'Tourist', [/^(Locals|Meet|Guides)/, /^HA \|/]],
  ['ReviewsScreen', 'demo', 'Tourist', [/^(Locals|Meet|Guides)/, /^HA \|/, /^See all$/]],
  ['LocalFoodScreen', 'demo', 'Tourist', ['Places', /^Food/, /(home|local|cook)/i]],
  ['ExperiencesScreen', 'demo', 'Tourist', ['Places', /^Experiences/]],
  ['TransportScreen', 'demo', 'Tourist', ['Home', /^Getting there/, /^All fare/, /(drivers|providers|companies)/i]],
  ['ExperienceStatusScreen', 'demo', 'Tourist', ['Stamps', /^Document an experience/, /^Cooking class/]],
  ['DocumentExperienceScreen', 'demo', 'Tourist', ['Stamps', /experience/i, /^(Add|Document|Share)/]],
  ['_MemorySheet', 'demo', 'Tourist', ['Stamps', /^Ajloun Forest/, /^Add$/]],
  ['ListingDetailScreen', 'demo', 'Tourist', ['Home', /^View$/]],
  ['ChooseCookScreen', 'demo', 'Guide', [/^Listings/, /^New listing/, /^Continue$/]],
  ['FinishRideScreen', 'demo', 'Transport provider', [/^Trips/, /^(Accept|Finish|Start)/, /^Finish/]],
];
(async () => { const out = fs.existsSync(f) ? JSON.parse(fs.readFileSync(f, 'utf8')) : {}; const only = process.env.ONLY && new RegExp(process.env.ONLY);
  for (const [cls, build, role, steps] of R) { if (only && !only.test(cls)) continue; let x; const key = cls + ' ' + build; try {
    x = build === 'app' && role !== 'guest' ? await F.in(role, { open: (r, o) => D.open(r, { ...o, url: APP, cov: 'reach' }) }) : await D.open(build === 'demo' ? 'reach_demo' : role, { url: build === 'demo' ? DEMO : APP, fresh: build === 'demo' || role === 'guest', cov: 'reach' });
    if (build === 'demo') { for (let i = 0; i < 20 && !(await x.find(/^Tourist \|/)).length; i++) await x.w(300); await x.tap(new RegExp('^' + role + ' \\|'), { wait: 5000 }); await x.w(900); }
    else if (role === 'guest') { await x.tap(/^Start exploring/, { tries: 12 }); await x.w(900); }
    const log = []; for (const s of steps) { const ok = s.fill ? (await x.fill(0, s.fill), true) : await x.tap(s, { tries: 6, wait: 3000 }); await x.settle(3000); log.push(String(s.fill || s) + ':' + (ok === true ? 'ok' : 'NO')); if (ok !== true) break; }
    const ev = await x.shot('reach/' + cls + '_' + build); const t = (await x.text()).slice(0, 900); out[key] = { when: new Date().toISOString(), opened: x.built.has(cls), log, evidence: ev, errors: x.errs.slice(0, 3), net: x.net.slice(0, 3), built: [...x.built].filter(c => /Screen|Sheet|Dialog/.test(c)) };
    console.log(x.built.has(cls) ? 'OPEN ' : 'miss ', key, log.join('  '), x.errs.length ? 'ERR ' + x.errs[0].slice(0, 150) : '', x.built.has(cls) ? '' : '\n      ' + t);
  } catch (e) { console.log('fail ', key, e.message.slice(0, 200)); } finally { if (x) await x.close(build === 'app' && role !== 'guest').catch(() => {}); } fs.writeFileSync(f, JSON.stringify(out, null, 1)); }
  process.exit(0); })();
