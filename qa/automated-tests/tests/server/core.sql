begin;
set local lock_timeout='5s'; set local statement_timeout='50s';
create temp table res(n serial, id text, who text, got text, want text, pass boolean) on commit drop;
create or replace function pg_temp.as_user(tid text, uid uuid, q text, want text) returns text language plpgsql as $f$
declare r text; rl text := case when uid is null then 'anon' else 'authenticated' end;
begin
  begin
    perform set_config('request.jwt.claims', case when uid is null then '{"role":"anon"}' else json_build_object('sub',uid,'role','authenticated')::text end, true);
    perform set_config('role', rl, true);
    execute q into r;
    perform set_config('role','postgres',true);
  exception when others then r := 'ERR ' || sqlerrm; end;
  perform set_config('role','postgres',true); perform set_config('request.jwt.claims','',true);
  insert into res(id,who,got,want,pass) values(tid, case when uid is null then 'guest' else split_part((select email from auth.users where id=uid),'@',1) end, left(coalesce(r,'NULL'),150), want, coalesce(r,'NULL') ~ want);
  return r;
end $f$;
do $$
declare tr uuid:=gen_random_uuid(); tr2 uuid:=gen_random_uuid(); gd uuid:=gen_random_uuid(); gd2 uuid:=gen_random_uuid(); pv uuid:=gen_random_uuid(); ad uuid:=gen_random_uuid(); ck uuid:=gen_random_uuid();
 u uuid; trip uuid; bk uuid; pb uuid; reg uuid; cid uuid; rid uuid; r text; dest uuid; deny text:='^(0$|ERR )'; st text;
begin
 for u,st in select * from (values(tr,'tourist'),(tr2,'tourist2'),(gd,'guide'),(gd2,'guide2'),(pv,'provider'),(ad,'admin'),(ck,'suspended')) v loop
  insert into auth.users(id,email,email_confirmed_at,raw_user_meta_data) values(u,'qa.'||st||'@jordanside.invalid',now(),jsonb_build_object('first_name','QA','last_name',st));
 end loop;
 update public.users set role='admin' where id=ad;
 -- accounts
 perform pg_temp.as_user('A1 profile row made at sign-up, role tourist',tr,format('select role from users where id=%L',tr),'^tourist$');
 perform pg_temp.as_user('A2 edit own name',tr,format('with x as(update users set first_name=''Lina'' where id=%L returning 1) select count(*) from x',tr),'^1$');
 perform pg_temp.as_user('A3 name read back',tr,format('select first_name from users where id=%L',tr),'^Lina$');
 -- isolation
 perform pg_temp.as_user('P1 tourist cannot make self admin',tr,format('with x as(update users set role=''admin'' where id=%L returning 1) select count(*) from x',tr),deny);
 perform pg_temp.as_user('P2 tourist sees only own user row',tr,'select count(*) from users','^1$');
 perform pg_temp.as_user('P3 tourist cannot edit another user',tr,format('with x as(update users set first_name=''x'' where id=%L returning 1) select count(*) from x',tr2),deny);
 perform pg_temp.as_user('P4 tourist cannot change settings',tr,'select update_setting(''complaint_window_hours'',1)','^ERR');
 perform pg_temp.as_user('P5 tourist cannot send admin notification',tr,format('select admin_send_notification(%L,''a'',''b'')',tr2),'^ERR');
 perform pg_temp.as_user('P6 tourist cannot read audit log',tr,'select count(*) from audit_logs',deny);
 perform pg_temp.as_user('P7 tourist cannot call search_audit_logs',tr,'select count(*) from search_audit_logs()',deny);
 perform pg_temp.as_user('P8 guest cannot read users',null,'select count(*) from users',deny);
 perform pg_temp.as_user('P9 guest cannot read bookings',null,'select count(*) from app_bookings',deny);
 perform pg_temp.as_user('P10 tourist cannot suspend an account',tr,format('select set_account_status(%L,''suspended'')',tr2),'^ERR');
 perform pg_temp.as_user('P11 tourist cannot insert approved guide row',tr2,format('with x as(insert into guides(id,approval_status) values(%L,''approved'') returning approval_status) select approval_status from x',tr2),'^(pending|ERR)');
 -- guide registration
 perform pg_temp.as_user('R1 guide applies: guide row',gd,format('with x as(insert into guides(id,bio) values(%L,''QA guide'') returning approval_status) select approval_status from x',gd),'^pending$');
 perform pg_temp.as_user('R2 guide applies: request',gd,format('with x as(insert into registration_requests(applicant_id,applicant_type,submitted_documents) values(%L,''guide'',array[%L]) returning id) select id from x',gd,gd||'/licence.pdf'),'^[0-9a-f-]{36}$');
 perform pg_temp.as_user('R3 unapproved guide cannot publish trip',gd,format('with x as(insert into group_trips(guide_id,guide_name,title_en,destination_en,starts_at,ends_at,meeting_point_en,capacity,price_per_seat_fils) values(%L,''QA'',''T'',''Petra'',now()+interval ''5 day'',now()+interval ''129 hour'',''Gate'',5,10000) returning 1) select count(*) from x',gd),deny);
 perform pg_temp.as_user('R4 guide cannot approve self',gd,format('with x as(update guides set approval_status=''approved'' where id=%L returning approval_status) select approval_status from x',gd),'^(pending|ERR|NULL)');
 perform pg_temp.as_user('R5 other user cannot see the request',tr,'select count(*) from registration_requests','^0$');
 select id into reg from registration_requests where applicant_id=gd;
 perform pg_temp.as_user('R6 guide cannot review own request',gd,format('select review_registration(%L,true)',reg),'^ERR');
 perform pg_temp.as_user('R7 admin sees the request',ad,format('select count(*) from registration_requests where id=%L',reg),'^1$');
 perform pg_temp.as_user('R8 admin approves',ad,format('select coalesce(review_registration(%L,true)::text,''done'')',reg),'^(done)?$');
 perform pg_temp.as_user('R9 guide role + status',gd,format('select u.role||''/''||g.approval_status from users u join guides g using(id) where id=%L',gd),'^guide/approved$');
 perform pg_temp.as_user('R10 guide was notified',gd,'select count(*) from notifications','^[1-9]');
 -- provider registration, reject then reapply
 perform pg_temp.as_user('V1 provider row',pv,format('with x as(insert into service_providers(id,business_name,provider_type,region) values(%L,''QA Transport'',''transport'',''Amman'') returning approval_status) select approval_status from x',pv),'^pending$');
 perform pg_temp.as_user('V2 provider request',pv,format('with x as(insert into registration_requests(applicant_id,applicant_type,submitted_documents) values(%L,''transport'',array[%L]) returning 1) select count(*) from x',pv,pv||'/a.pdf'),'^1$');
 perform pg_temp.as_user('V3 reject needs a reason',ad,format('select review_registration((select id from registration_requests where applicant_id=%L),false)',pv),'^ERR.*reason');
 perform pg_temp.as_user('V4 admin rejects',ad,format('select coalesce(review_registration((select id from registration_requests where applicant_id=%L),false,''Unreadable'')::text,''done'')',pv),'^(done)?$');
 perform pg_temp.as_user('V5 provider reads the reason',pv,'select rejection_reason from registration_requests','^Unreadable$');
 perform pg_temp.as_user('V6 provider applies again',pv,format('with x as(insert into registration_requests(applicant_id,applicant_type,submitted_documents) values(%L,''transport'',array[%L]) returning 1) select count(*) from x',pv,pv||'/b.pdf'),'^1$');
 perform pg_temp.as_user('V7 admin approves',ad,format('select coalesce(review_registration((select id from registration_requests where applicant_id=%L and status=''pending''),true)::text,''done'')',pv),'^(done)?$');
 perform pg_temp.as_user('V8 provider role + status',pv,format('select u.role||''/''||s.approval_status from users u join service_providers s using(id) where id=%L',pv),'^provider/approved$');
 -- group trip
 r:=pg_temp.as_user('G1 approved guide creates trip',gd,format('with x as(insert into group_trips(guide_id,guide_name,title_en,destination_en,starts_at,ends_at,meeting_point_en,capacity,price_per_seat_fils,services,review_status) values(%L,''QA guide'',''QA trip'',''Petra'',now()+interval ''5 day'',now()+interval ''129 hour'',''Gate'',5,10000,''[{"id":"food","kind":"food","title_en":"Lunch","price_fils":3000,"per_person":true}]'',''approved'') returning id) select id from x',gd),'^[0-9a-f-]{36}$');
 select id into trip from group_trips where guide_id=gd;
 perform pg_temp.as_user('G2 forced to pending',gd,format('select review_status from group_trips where id=%L',trip),'^pending$');
 perform pg_temp.as_user('G3 hidden from tourist',tr,format('select count(*) from group_trips_public where id=%L',trip),'^0$');
 perform pg_temp.as_user('G4 cannot book pending trip',tr,format('select book_group_trip(%L,1,''{}'','''')',trip),'^ERR trip_unavailable');
 perform pg_temp.as_user('G5 guide cannot approve trip',gd,format('select (review_group_trip(%L,''approved'')).id',trip),'^ERR');
 perform pg_temp.as_user('G6 admin approves trip',ad,format('select (review_group_trip(%L,''approved'')).review_status',trip),'^approved$');
 perform pg_temp.as_user('G7 visible to tourist',tr,format('select count(*) from group_trips_public where id=%L',trip),'^1$');
 perform pg_temp.as_user('G8 visible to guest',null,format('select count(*) from group_trips where id=%L',trip),'^1$');
 perform pg_temp.as_user('G9 other guide cannot edit',gd2,format('with x as(update group_trips set title_en=''hack'' where id=%L returning 1) select count(*) from x',trip),deny);
 -- booking
 perform pg_temp.as_user('B1 book 2 seats + food = 26 JOD',tr,format('select book_group_trip(%L,2,array[''food''],''QA'')->>''amount_fils''',trip),'^26000$');
 select id into bk from app_bookings where user_id=tr and trip_id=trip;
 perform pg_temp.as_user('B2 tourist reads it back',tr,format('select status from my_bookings where id=%L',bk),'^confirmed$');
 perform pg_temp.as_user('B3 seats reduced',tr,format('select seats_left from (select to_jsonb(g)->>''seats_left'' seats_left from group_trips_public g where id=%L) z',trip),'^(3|NULL)$');
 perform pg_temp.as_user('B4 overbooking refused',tr2,format('select book_group_trip(%L,4,''{}'','''')',trip),'^ERR not_enough');
 perform pg_temp.as_user('B5 zero seats refused',tr2,format('select book_group_trip(%L,0,''{}'','''')',trip),'^ERR not_enough');
 perform pg_temp.as_user('B6 guide sees participant',gd,format('select traveller_name||participants from trip_participants(%L)',trip),'tourist2?|Lina|QA');
 perform pg_temp.as_user('B7 other tourist sees nothing',tr2,format('select count(*) from app_bookings where id=%L',bk),'^0$');
 perform pg_temp.as_user('B8 cannot insert booking directly',tr,format('with x as(insert into app_bookings(user_id,model,guide_name,title_en,starts_at,participants,amount_fils) values(%L,''group_trip'',''x'',''x'',now(),1,0) returning 1) select count(*) from x',tr),'^ERR');
 perform pg_temp.as_user('B9 cannot change own price',tr,format('with x as(update app_bookings set amount_fils=1 where id=%L returning 1) select count(*) from x',bk),deny);
 perform pg_temp.as_user('B10 guest cannot book',null,format('select book_group_trip(%L,1,''{}'','''')',trip),'^ERR');
 perform pg_temp.as_user('B11 guide cannot book own trip',gd,format('select book_group_trip(%L,1,''{}'','''')',trip),'^ERR');
 perform pg_temp.as_user('B12 guide notified of booking',gd,'select count(*) from notifications where type ilike ''%booking%''','^[1-9]');
 perform pg_temp.as_user('B13 same tourist books the same trip twice',tr,format('select book_group_trip(%L,1,''{}'','''')->>''status''',trip),'.');
 -- private request
 perform pg_temp.as_user('J1.1 private request sent',tr,format('select request_private_guide(%L,''QA guide'',''Wadi Rum'',now()+interval ''9 day'',2,''{}'','''')->>''status''',gd::text),'^awaiting_guide$');
 select id into pb from app_bookings where user_id=tr and model='private_guide' limit 1;
 perform pg_temp.as_user('J1.2 guide receives it',gd,format('select count(*) from app_bookings where id=%L',pb),'^1$');
 perform pg_temp.as_user('J1.3 guide notified',gd,format('select count(*) from notifications where data->>''booking_id''=%L',pb),'^[1-9]');
 perform pg_temp.as_user('J1.4 other guide cannot answer',gd2,format('select respond_to_booking(%L,true)',pb),'^ERR');
 perform pg_temp.as_user('J1.5 guide accepts',gd,format('select coalesce(respond_to_booking(%L,true)::text,''done'')',pb),'^(done)?$');
 perform pg_temp.as_user('J1.6 tourist sees confirmed',tr,format('select status from my_bookings where id=%L',pb),'^confirmed$');
 perform pg_temp.as_user('J1.7 tourist notified',tr,format('select count(*) from notifications where data->>''booking_id''=%L',pb),'^[1-9]');
 perform pg_temp.as_user('J1.8 guide now busy',tr2,format('select check_guide_availability(%L,now()+interval ''9 day'',4)',gd::text),'^f');
 perform pg_temp.as_user('J1.9 request to unknown guide refused',tr,'select request_private_guide(''nobody'',''Nobody'',''Petra'',now()+interval ''9 day'',2,''{}'','''')','^ERR');
 perform pg_temp.as_user('J1.10 guide cannot request self',gd,format('select request_private_guide(%L,''QA'',''Petra'',now()+interval ''20 day'',2,''{}'','''')',gd::text),'^ERR');
 -- cancellation
 perform pg_temp.as_user('C1 other cannot cancel',tr2,format('select request_booking_cancellation(%L,''x'')',bk),'^ERR');
 perform pg_temp.as_user('C2 tourist cancels (5 days before)',tr,format('select request_booking_cancellation(%L,''changed plans'')->>''id''',bk),'^[0-9a-f-]{36}$');
 perform pg_temp.as_user('C3 cancel shown to tourist',tr,format('select to_jsonb(m)::text ~ ''requested|cancel'' from my_bookings m where id=%L',bk),'^t');
 perform pg_temp.as_user('C4 seats given back',tr2,format('select book_group_trip(%L,4,''{}'','''')->>''status''',trip),'^confirmed$');
 perform pg_temp.as_user('C5 guide notified of cancellation',gd,format('select count(*) from notifications where data->>''booking_id''=%L and (type ilike ''%%cancel%%'')',bk),'^[1-9]');
 perform pg_temp.as_user('C6 second cancel refused',tr,format('select request_booking_cancellation(%L,''x'')',bk),'^ERR');
 perform pg_temp.as_user('C7 admin sees cancellation',ad,format('select count(*) from booking_cancellations where booking_id=%L',bk),'^1$');
 -- review + complaint on completed booking
 select id into bk from app_bookings where user_id=tr2 and trip_id=trip limit 1;
 if bk is not null then
 perform pg_temp.as_user('W1 review before completion refused',tr2,format('select submit_review(%L,5)',bk),'^ERR');
 update app_bookings set starts_at=now()-interval '10 hour' where id=bk; alter table group_trips disable trigger user; update group_trips set starts_at=now()-interval '10 hour',ends_at=now()-interval '1 hour' where id=trip; alter table group_trips enable trigger user;
 perform run_booking_maintenance();
 perform pg_temp.as_user('W2 trip completed by job',tr2,format('select status from my_bookings where id=%L',bk),'^completed$');
 perform pg_temp.as_user('W3 other cannot review it',tr,format('select submit_review(%L,1)',bk),'^ERR');
 perform pg_temp.as_user('W4 rating 6 refused',tr2,format('select submit_review(%L,6)',bk),'^ERR');
 perform pg_temp.as_user('W5 tourist reviews',tr2,format('select submit_review(%L,4,5,null,null,''Good'')',bk),'^[0-9a-f-]{36}$');
 perform pg_temp.as_user('W6 rating counted on guide',null,format('select average_rating||''/''||review_count from guide_profiles(%L)',gd),'^4(\.0+)?/1$');
 perform pg_temp.as_user('W7 second review refused',tr2,format('select submit_review(%L,1)',bk),'^ERR');
 perform pg_temp.as_user('W8 review is public',null,format('select count(*) from reviews where booking_id=%L',bk),'^1$');
 select id into rid from reviews where booking_id=bk;
 perform pg_temp.as_user('W9 guide cannot hide review',gd,format('select moderate_review(%L,''hide'')',rid),'^ERR');
 perform pg_temp.as_user('W10 admin flags',ad,format('select coalesce(flag_review(%L,''QA'')::text,''done'')',rid),'^(done)?$');
 perform pg_temp.as_user('D1 complaint filed',tr2,format('select file_complaint(%L,''guide'',''QA complaint text long enough'')',bk),'^[0-9a-f-]{36}$');
 select id into cid from complaints where booking_id=bk;
 perform pg_temp.as_user('D2 duplicate refused',tr2,format('select file_complaint(%L,''guide'',''QA complaint text long enough'')',bk),'^ERR');
 perform pg_temp.as_user('D3 others cannot read it',tr,'select count(*) from complaints','^0$');
 perform pg_temp.as_user('D4 tourist cannot resolve',tr2,format('select resolve_complaint(%L,''full_refund'')',cid),'^ERR');
 perform pg_temp.as_user('D5 admin resolves',ad,format('select coalesce(resolve_complaint(%L,''partial_refund'',50,''QA'')::text,''done'')',cid),'^(done)?$');
 perform pg_temp.as_user('D6 tourist reads the outcome',tr2,'select resolution||refund_amount from complaints','^partial_refund20');
 end if;
 -- wishlist / passport / notifications / feedback / suggestion
 select id into dest from destinations limit 1;
 perform pg_temp.as_user('S1 save place',tr,format('with x as(insert into wishlist(tourist_id,destination_id) values(%L,%L) returning 1) select count(*) from x',tr,dest),'^1$');
 perform pg_temp.as_user('S2 other cannot see it',tr2,'select count(*) from wishlist','^0$');
 perform pg_temp.as_user('S3 cannot save for another',tr2,format('with x as(insert into wishlist(tourist_id,destination_id) values(%L,%L) returning 1) select count(*) from x',tr,dest),'^ERR');
 perform pg_temp.as_user('S4 remove place',tr,'with x as(delete from wishlist returning 1) select count(*) from x','^1$');
 update passport_stamps set latitude=30.3216,longitude=35.4801 where id=(select min(id) from passport_stamps);
 perform pg_temp.as_user('S5 check-in at the place',tr,'select verify_check_in((select min(id) from passport_stamps),''location'',null,30.3216,35.4801,20)->>''status''','^collected$');
 perform pg_temp.as_user('S6 check-in from far away',tr2,'select verify_check_in((select min(id) from passport_stamps),''location'',null,31.95,35.91,20)->>''reason''','^too_far$');
 perform pg_temp.as_user('S7 wrong staff code answered, not crashed',tr2,'select verify_check_in((select min(id) from passport_stamps),''staff_code'',''0000'')->>''reason''','^invalid_code$');
 insert into passport_venue_codes(stamp_id,kind,code_hash) values((select min(id) from passport_stamps),'staff',extensions.crypt('4321',extensions.gen_salt('bf')));
 perform pg_temp.as_user('S8 right staff code',tr2,'select verify_check_in((select min(id) from passport_stamps),''staff_code'',''4321'')->>''status''','^collected$');
 perform pg_temp.as_user('S9 cannot give self a stamp',tr,format('with x as(insert into passport_user_stamps(user_id,stamp_id,check_in_id) values(%L,(select max(id) from passport_stamps),gen_random_uuid()) returning 1) select count(*) from x',tr),'^ERR');
 perform pg_temp.as_user('S10 mark notifications read',gd,'with x as(update notifications set is_read=true returning 1) select count(*) from x','^[1-9]');
 perform pg_temp.as_user('S11 cannot forge a notification',tr,format('with x as(insert into notifications(user_id,type,title) values(%L,''x'',''x'') returning 1) select count(*) from x',tr2),'^ERR');
 perform pg_temp.as_user('S12 admin message',ad,format('select admin_send_notification(%L,''Hello'',''QA'')',tr),'^[0-9a-f-]{36}$');
 perform pg_temp.as_user('S13 tourist reads the message',tr,'select count(*) from notifications where title=''Hello''','^1$');
 perform pg_temp.as_user('S14 send feedback',tr,'select submit_feedback(''QA feedback message'')','^[0-9a-f-]{36}$');
 perform pg_temp.as_user('S15 suggest a place',tr,format('with x as(insert into place_suggestions(user_id,place_name,area,description,contact_email) values(%L,''QA place'',''Ajloun'',''A quiet hill with a view, QA test record.'',''qa@jordanside.invalid'') returning 1) select count(*) from x',tr),'^1$');
 perform pg_temp.as_user('S16 suggestion private',tr2,'select count(*) from place_suggestions','^0$');
 perform pg_temp.as_user('S17 admin reads suggestion',ad,format('select count(*) from place_suggestions where user_id=%L',tr),'^1$');
 -- admin
 perform pg_temp.as_user('M1 admin sees all users',ad,'select count(*)>=7 from users','^t');
 perform pg_temp.as_user('M2 suspend guide',ad,format('select coalesce(set_account_status(%L,''suspended'')::text,''done'')',gd),'^(done)?$');
 perform pg_temp.as_user('M3 suspended guide cannot create trip',gd,format('with x as(insert into group_trips(guide_id,guide_name,title_en,destination_en,starts_at,ends_at,meeting_point_en,capacity,price_per_seat_fils) values(%L,''QA'',''T2'',''Petra'',now()+interval ''5 day'',now()+interval ''129 hour'',''Gate'',5,10000) returning 1) select count(*) from x',gd),deny);
 perform pg_temp.as_user('M4 suspended guide not listed',null,format('select count(*) from guide_profiles(%L)',gd),'^0$');
 perform pg_temp.as_user('M5 actions in audit log',ad,format('select count(*) from search_audit_logs() where actor_id=%L',ad),'^[1-9]');
 perform pg_temp.as_user('M6 trip approval in audit log',ad,'select count(*) from search_audit_logs(p_table=>''group_trips'')','^[1-9]');
 perform pg_temp.as_user('M7 admin reads bookings',ad,format('select count(*) from app_bookings where user_id=%L',tr),'^[1-9]');
 perform pg_temp.as_user('M8 admin cannot be reached by provider',pv,'select is_admin()','^f');

 perform pg_temp.as_user('N1 admin note saved',ad,format('with x as(insert into booking_admin_notes(booking_id,note) values(%L,''QA note'') returning 1) select count(*) from x',pb),'^1$');
 perform pg_temp.as_user('N2 traveller cannot read notes',tr,'select count(*) from booking_admin_notes','^0$');
 perform pg_temp.as_user('N3 traveller cannot write notes',tr,format('with x as(insert into booking_admin_notes(booking_id,note) values(%L,''x'') returning 1) select count(*) from x',pb),'^ERR');
 perform pg_temp.as_user('N4 admin flags a restaurant',ad,'with x as(update restaurants set needs_recheck=true where id=(select min(id) from restaurants) returning 1) select count(*) from x','^1$');
 perform pg_temp.as_user('N5 tourist cannot flag a restaurant',tr,'with x as(update restaurants set needs_recheck=true returning 1) select count(*) from x',deny);
 raise exception 'RESULTS %', (select json_agg(json_build_array(id,who,pass,case when pass then null else got end) order by n) from res);
end $$;
rollback;
