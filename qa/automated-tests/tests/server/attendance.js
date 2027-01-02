// Rule checks for 20261228010001 and 010002, rolled back at the end.
const {Client}=require('./pg'),fs=require('fs');(async()=>{
const c=new Client({host:'127.0.0.1',port:+(process.env.QA_RULES_PORT||54358),user:'postgres',password:'postgres',database:'postgres'});await c.connect();
let ok=0,bad=0;const REC=[];process.on('exit',()=>require('./pg').save('attendance',REC));const T=(n,v,x)=>{REC.push({n,pass:!!v,got:v?undefined:x});v?ok++:(bad++,console.log('FAIL',n,x??''))};
await c.query('begin');
if(!(await c.query("select to_regclass('public.booking_codes') t")).rows[0].t)for(const f of process.argv.slice(2))await c.query(fs.readFileSync(f,'utf8'));
const id={};for(const r of (await c.query("select id,email from users")).rows)id[r.email.split('@')[0].replace('qa.','')]=r.id;
const as=async(who,sql,p)=>{await c.query('savepoint s');try{
  await c.query("select set_config('request.jwt.claims',$1,true)",[JSON.stringify(who?{sub:id[who],role:'authenticated'}:{role:'anon'})]);
  await c.query('set local role '+(who?'authenticated':'anon'));
  const r=await c.query(sql,p);await c.query("reset role");await c.query("select set_config('request.jwt.claims','',true)");return {rows:r.rows,v:r.rows[0]&&Object.values(r.rows[0])[0]}}
 catch(e){await c.query('rollback to s');return {err:e.message}}};
const no=async(n,who,sql,p,want)=>{const r=await as(who,sql,p);T(n,r.err&&(!want||r.err.includes(want)),r.err||'was allowed '+JSON.stringify(r.v))};
const yes=async(n,who,sql,p)=>{const r=await as(who,sql,p);T(n,!r.err,r.err);return r.v};
const q=(s,p)=>c.query(s,p);
await q('delete from reward_vouchers');await q('delete from booking_cancellations');
const mk=async(from,to,o={})=>{const t=(await q(`insert into app_bookings(user_id,model,guide_id,guide_key,guide_name,title_en,title_ar,starts_at,participants,amount_fils,amount_complete,status)
 values($1,'private_guide',$2,$3,'QA Guide','T','ت',now()+$4::interval,2,30000,$5,$6) returning id`,[id[o.user||'tourist'],o.guide===null?null:id.guide,id.guide,from,o.exact??true,o.status||'confirmed'])).rows[0].id;return t};
const code=b=>as('tourist','select my_booking_code($1)',[b]).then(r=>r.v);
const chk=(c,who='guide')=>as(who,'select check_in_booking($1)',[c]).then(r=>r.v||r);
// Starts in 1 hour.
const b1=await mk('1 hour');const k=await code(b1);
T('code looks right',/^[A-HJKMNP-Z2-9]{6}$/.test(k?.code),JSON.stringify(k));T('same code again',(await code(b1)).code===k.code);
await no('other traveller cannot read the code','tourist2','select my_booking_code($1)',[b1],'not found');
await no('guide cannot read the code','guide','select my_booking_code($1)',[b1],'not found');
await no('guest cannot',null,'select my_booking_code($1)',[b1]);
for(const t of ['booking_codes','check_in_misses'])for(const w of ['tourist','guide','admin'])await no(t+' closed to '+w,w,'select * from '+t);
for(const w of ['tourist','guide'])T('attendance table empty for '+w,((await as(w,'select * from booking_attendance')).rows||[]).length===0);
await no('no direct write','guide',"insert into booking_attendance(booking_id,status) values($1,'present')",[b1]);
await no('helper closed','guide','select points_ledger($1)',[id.guide]);await no('rows closed','tourist','select impact_rows(null)');
T('waiting private request has no code',(await code(await mk('5 hours','',{status:'awaiting_guide'})))===null);
const orphan=await mk('5 hours');await q('update app_bookings set guide_id=null where id=$1',[orphan]);T('no guide, no code',(await code(orphan))===null);
T('wrong code',(await chk('ZZZZZZ')).result==='unknown');
T('another guide cannot use it',(await chk(k.code,'newguide')).result==='unknown');
T('traveller cannot check in himself',(await chk(k.code,'tourist')).result==='unknown');
await no('guest cannot check in',null,'select check_in_booking($1)',[k.code]);
await no('absent before start','guide','select mark_booking_absent($1,true)',[b1],'once the trip');
let l=(await as('guide','select guide_attendance()')).rows.map(r=>r.guide_attendance);T('list shows it',l.some(x=>x.booking===b1&&x.status===null));T('list has no code',!JSON.stringify(l).includes(k.code));
T('other guide list',!(await as('newguide','select guide_attendance()')).rows.some(r=>r.guide_attendance.booking===b1));
const pts=async w=>(await as(w,'select my_points()')).v.entries.filter(e=>e.kind==='privateGuide'||e.kind==='groupTrip');
const p0=(await pts('tourist')).length;
T('qr text accepted',(await chk('jordanside:trip:'+k.code.toLowerCase())).result==='ok');
T('second time says already',(await chk(k.code.slice(0,3)+' '+k.code.slice(3))).result==='already');
T('one row',(await q('select count(*)::int n from booking_attendance where booking_id=$1',[b1])).rows[0].n===1);
T('one notification',(await q("select count(*)::int n from notifications where type='checked_in' and data->>'booking_id'=$1",[b1])).rows[0].n===1);
T('no points before the end',(await pts('tourist')).length===p0);T('traveller sees present',(await code(b1)).status==='present');
T('no impact before the end',!(await as('tourist','select my_impact()')).rows.some(r=>r.my_impact.ref===b1));
// Ended yesterday.
await q("update app_bookings set starts_at=((now() at time zone 'Asia/Amman')::date-1+time '10:00') at time zone 'Asia/Amman' where id=$1",[b1]);
let g=await pts('tourist');T('150 points after the end',g.length===p0+1&&g.some(e=>e.id==='trip:'+b1&&e.points===150),JSON.stringify(g));
await q('select run_booking_maintenance()');g=await pts('tourist');T('no second time after completion',g.filter(e=>e.id==='trip:'+b1).length===1);
const im=(await as('tourist','select my_impact()')).rows.map(r=>r.my_impact);T('impact has it',im.some(x=>x.ref===b1&&x.amount_fils===30000&&x.exact===true&&x.who==='QA Guide'),JSON.stringify(im));
T('impact of another person is separate',!(await as('tourist2','select my_impact()')).rows.some(r=>r.my_impact.ref===b1));
await no('impact needs an account',null,'select my_impact()');
await q("insert into booking_cancellations(booking_id,status) values($1,'requested')",[b1]);T('cancelled: no points',!(await pts('tourist')).some(e=>e.id==='trip:'+b1));T('cancelled: no code',(await code(b1))===null);
await q("update booking_cancellations set status='rejected' where booking_id=$1",[b1]);T('rejected cancellation: points stay',(await pts('tourist')).some(e=>e.id==='trip:'+b1));
// Not attended.
const b2=await mk('-3 hours');await q("update app_bookings set starts_at=now()-interval '1 minute' where id=$1",[b2]);const k2=await code(b2);
await yes('absent','guide','select mark_booking_absent($1,true)',[b2]);await yes('absent twice','guide','select mark_booking_absent($1,true)',[b2]);
T('traveller sees absent',(await code(b2)).status==='absent');await no('other guide cannot mark','newguide','select mark_booking_absent($1,true)',[b2],'not found');
await yes('take back','guide','select mark_booking_absent($1,false)',[b2]);T('open again',(await code(b2)).status===null);
await yes('absent again','guide','select mark_booking_absent($1,true)',[b2]);T('code replaces absent',(await chk(k2.code)).result==='ok');
await no('present cannot become absent','guide','select mark_booking_absent($1,true)',[b2],'already');await no('present cannot be removed','guide','select mark_booking_absent($1,false)',[b2],'already');
const b3=await mk('5 hours');T('too early',(await chk((await code(b3)).code)).result==='early');
const b4=await mk('-4 days');T('too late',(await chk((await code(b4)).code)).result==='late');await no('absent too late','guide','select mark_booking_absent($1,true)',[b4],'too late');
await q("update app_bookings set status='completed' where id=$1",[b4]);T('completed without attendance: no points',!(await pts('tourist')).some(e=>e.id==='trip:'+b4));
for(let i=0;i<20;i++)await chk('AAAAA'+'23456789ABCDEFGHJKMN'[i]);T('guessing stops',(await chk('AAAAAA')).result==='wait');
T('another guide not blocked',(await chk('AAAAAA','newguide')).result==='unknown');
// Food, ride, activity totals.
await no('totals admin only','tourist','select impact_totals()',[],'admin');const tot=(await as('admin','select impact_totals()')).rows.map(r=>r.impact_totals);
const all=tot.find(x=>x.kind===null&&!x.test);T('totals add up',all&&all.amount_fils===tot.filter(x=>x.kind&&!x.test).reduce((a,x)=>a+x.amount_fils,0),JSON.stringify(tot));
T('totals match rows',(await q("select coalesce(sum(amount_fils),0)::int s from impact_rows(null)")).rows[0].s===tot.filter(x=>x.kind===null).reduce((a,x)=>a+x.amount_fils,0));
T('admin reads attendance',(await as('admin','select * from booking_attendance')).rows.length>=2);
T('attendance is in the audit log',(await q("select count(*)::int n from audit_logs where table_name='booking_attendance'")).rows[0].n>0);
T('codes are not in the audit log',(await q("select count(*)::int n from audit_logs where table_name='booking_codes'")).rows[0].n===0);
// Vouchers.
const rw=(await q("insert into rewards(category,kind,cost,title_en,title_ar,partner_en,partner_ar,use_en,use_ar,days) values('gifts','gift',10,'Test gift','هدية فحص','Test partner','شريك فحص','Show it','اعرضه',30) returning id")).rows[0].id;
const vid=await yes('take reward with trip points','tourist','select take_reward($1)',[rw]);const vc=(await q('select code from reward_vouchers where id=$1',[vid])).rows[0].code;
await no('voucher check admin only','tourist','select check_voucher($1)',[vc],'admin');const vv=async(u,x=vc)=>(await as('admin','select check_voucher($1,$2)',[x,u])).v;
T('look',(await vv(false)).result==='ready');T('look again',(await vv(false)).result==='ready');T('use',(await vv(true,' '+vc.toLowerCase())).result==='used_now');T('used',(await vv(true)).result==='used');T('unknown',(await vv(false,'JS-NOPE')).result==='unknown');
T('no name in the answer',!JSON.stringify(await vv(false)).includes(id.tourist));await no('traveller cannot use it again','tourist','select use_voucher($1)',[vid]);
await c.query('rollback');console.log(ok,'passed',bad,'failed');await c.end();process.exitCode=bad?1:0})().catch(e=>{console.log('CRASH',e.message,e.where||'');process.exit(1)});
