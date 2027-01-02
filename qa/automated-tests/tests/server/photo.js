// The new stamp points (20261228030001) and experience requests (20261228020001). Rolled back.
const {Client}=require('./pg');(async()=>{const c=new Client({host:'127.0.0.1',port:+(process.env.QA_RULES_PORT||54358),user:'postgres',password:'postgres',database:'postgres'});await c.connect();
let ok=0,bad=0;const REC=[];process.on('exit',()=>require('./pg').save('photo',REC));const T=(n,v,x)=>{REC.push({n,pass:!!v,got:v?undefined:x});v?ok++:(bad++,console.log('FAIL',n,x===undefined?'':JSON.stringify(x)))};await c.query('begin');
const id={};for(const r of (await c.query("select id,email from users")).rows)id[r.email.split('@')[0].replace('qa.','')]=r.id;
const as=async(who,sql,p)=>{await c.query('savepoint s');try{await c.query("select set_config('request.jwt.claims',$1,true)",[JSON.stringify(who?{sub:id[who],role:'authenticated'}:{role:'anon'})]);await c.query('set local role '+(who?'authenticated':'anon'));const r=await c.query(sql,p);await c.query('reset role');return {rows:r.rows,v:r.rows[0]&&Object.values(r.rows[0])[0]}}catch(e){await c.query('rollback to s');return {err:e.message}}};
const pts=(await c.query("select * from discovery_points")).rows;const NEW=['rainbow-street-walk','jerash-oval-plaza','jerash-hadrians-arch','aqaba-reef-shore','aqaba-gulf-beach','dead-sea-amman-beach','dana-village-view','qusayr-amra-domes','salt-old-houses'];
T('21 points',pts.length===21);T('guest reads points',(await as(null,'select id from discovery_points')).rows?.length===21);
let n=0;for(const p of pts.filter(p=>NEW.includes(p.id))){await c.query('delete from discovery_visits');await c.query('delete from passport_user_stamps');await c.query('delete from passport_check_ins');
 const sub=async(u,la,off)=>{const v=crypto.randomUUID(),path=id[u]+'/'+v+'.jpg';await c.query("insert into storage.objects(bucket_id,name,owner,metadata) values('mission-photos',$1,$2,'{\"size\":1000}')",[path,id[u]]);
  return (await as(u,"select submit_discovery_visit($1,$2,null,$3,now(),now(),$4,$5,20,false,$6,1000,'x')",[v,p.id,crypto.randomUUID(),p.latitude+off,p.longitude,path]))};
 let r=await sub('tourist2',0,0.003);T(p.id+' refuses 330 m away',r.v?.reason==='too_far',r);
 r=await sub('tourist2',0,0.0005);T(p.id+' accepts 55 m away',r.v?.status==='official',r);
 T(p.id+' gives its stamp',(await c.query('select 1 from passport_user_stamps where user_id=$1 and stamp_id=$2',[id.tourist2,p.stamp_id])).rowCount===1)}
await c.query('delete from passport_user_stamps');await c.query('delete from passport_check_ins');
for(const s of (await c.query('select * from passport_stamps')).rows){await c.query('delete from passport_user_stamps');await c.query('delete from passport_check_ins');let r=await as('tourist2',"select verify_check_in($1,'location',null,$2,$3,20)",[s.id,s.latitude+0.01,s.longitude]);T(s.id+' location far',r.v?.reason==='too_far',r);r=await as('tourist2',"select verify_check_in($1,'location',null,$2,$3,20)",[s.id,s.latitude,s.longitude]);T(s.id+' location here',r.v?.status==='collected',r)}
// trigger functions are closed to the API but still run
for(const f of ['handle_new_user','sync_listing_price','handle_user_confirmed'])for(const w of [null,'tourist'])T(f+' closed '+w,/permission denied/.test((await as(w,`select ${f}()`)).err||''));
T('guest reads photos with credit',(await as(null,"select 1 from destination_photos where author is null or license is null or source_url is null")).rows?.length===0);
console.log(ok+' passed',bad+' failed');await c.query('rollback');await c.end()})().catch(e=>{console.log('EXC',e.message);process.exit(1)})
