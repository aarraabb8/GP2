// Local groups and activities, home cooks and rides, problem reports, and the
// rewards travellers get for points. Read from the server tables; every change
// goes through a server function that checks is_admin() itself.

import { useState, type ReactNode } from 'react';
import { api, useAdminState, type ServicesData, type VoucherCheck } from '../data/api';
import { Card, Empty, fmtDate, fmtDateTime, PageHeader, StatusPill, useFeedback } from '../components/ui';
import { getLang, t } from '../i18n';

type Row = Record<string, any>;

export const jod = (fils: unknown) => `JOD ${(Number(fils ?? 0) / 1000).toFixed(2).replace(/\.00$/, '')}`;
const TOWNS: Record<string, string> = { amman: 'Amman', madaba: 'Madaba', jerash: 'Jerash', ajloun: 'Ajloun', deadSea: 'Dead Sea', karak: 'Karak', dana: 'Dana', wadiMusa: 'Wadi Musa', wadiRum: 'Wadi Rum', aqaba: 'Aqaba' };
export const town = (id: string) => t(TOWNS[id] ?? id);

/** The page only when the server has these tables. */
function Service({ title, sub, children }: { title: string; sub: string; children: (d: ServicesData, name: (id: string) => string) => ReactNode }) {
  const { services } = useAdminState();
  return (
    <>
      <PageHeader title={title} sub={sub} />
      {services === undefined && <Card><Empty text={t('Not available with sample data.')} /></Card>}
      {services === 'missing' && <Card><Empty text={t('This part is not switched on for the server yet, so the app shows it as “Not active yet”.')} /></Card>}
      {services && services !== 'missing' && children(services, (id) => services.names[id] ?? `${id.slice(0, 8)}…`)}
    </>
  );
}

function useDecide() {
  const { run, confirm } = useFeedback();
  return {
    run,
    approve: (fn: string, args: Row, done: string) => run(() => api.callService!(fn, { ...args, p_decision: 'approved', p_note: null }), done),
    refuse: async (fn: string, args: Row, decision: 'rejected' | 'suspended', what: string) => {
      const reason = await confirm({
        title: decision === 'suspended' ? t('Suspend {what}?', { what }) : t('Reject {what}?', { what }),
        body: t('The reason is sent to the owner.'),
        confirmLabel: decision === 'suspended' ? t('Suspend') : t('Reject'),
        danger: true,
        needReason: true,
        reasonLabel: t('Reason (sent to the owner)'),
      });
      if (reason !== null) run(() => api.callService!(fn, { ...args, p_decision: decision, p_note: reason }), t('Saved. The owner gets a notification.'));
    },
  };
}

const Buttons = ({ status, approve, reject, suspend }: { status: string; approve: () => void; reject: () => void; suspend?: () => void }) => (
  <div className="row end">
    {status !== 'approved' && status !== 'cancelled' && <button className="btn btn-primary btn-sm" onClick={approve}>{t('Approve')}</button>}
    {status === 'pending' && <button className="btn btn-danger btn-sm" onClick={reject}>{t('Reject')}</button>}
    {status === 'approved' && <button className="btn btn-danger btn-sm" onClick={suspend ?? reject}>{suspend ? t('Suspend') : t('Hide')}</button>}
  </div>
);

const waitingFirst = (key: string) => (a: Row, b: Row) => Number(b[key] === 'pending') - Number(a[key] === 'pending');

export function Activities() {
  const d = useDecide();
  return (
    <Service title={t('Groups & activities')} sub={t('Local groups that organise hikes, trails, camping and evenings. Check the group first (its page and phone), then every activity it adds.')}>
      {(s, name) => {
        const group = new Map(s.groups.map((g) => [g.id, g]));
        const taken = (id: string) => s.joins.filter((j) => j.activity_id === id && j.status === 'joined').reduce((n, j) => n + Number(j.people), 0);
        return (
          <>
            <Card title={t('Groups')}>
              {s.groups.length === 0 ? <Empty text={t('No groups yet.')} /> : (
                <table>
                  <thead><tr><th>{t('Group')}</th><th>{t('Town')}</th><th>{t('Contact')}</th><th>{t('Status')}</th><th /></tr></thead>
                  <tbody>{[...s.groups].sort(waitingFirst('status')).map((g) => (
                    <tr key={g.id}>
                      <td>
                        <strong>{g.name}</strong>
                        <div className="small">{g.about}</div>
                        <div className="muted small">
                          {t('Owner')}: {name(g.owner_id)} · {fmtDate(g.created_at)}
                          {g.licence && <> · {t('Licence written by the group (not checked)')}: {g.licence}</>}
                        </div>
                        {g.review_note && <div className="muted small">{t('Note')}: {g.review_note}</div>}
                      </td>
                      <td>{town(g.town)}</td>
                      <td className="nowrap"><bdi>{g.contact_phone}</bdi>{g.link && <div><a href={g.link} target="_blank" rel="noopener noreferrer">{t('Open the page')}</a></div>}</td>
                      <td><StatusPill status={g.status} /></td>
                      <td><Buttons status={g.status}
                        approve={() => d.approve('review_activity_group', { p_group: g.id }, t('Group approved'))}
                        reject={() => void d.refuse('review_activity_group', { p_group: g.id }, 'rejected', g.name)}
                        suspend={() => void d.refuse('review_activity_group', { p_group: g.id }, 'suspended', g.name)} /></td>
                    </tr>
                  ))}</tbody>
                </table>
              )}
            </Card>
            <Card title={t('Activities')}>
              {s.activities.length === 0 ? <Empty text={t('No activities yet.')} /> : (
                <table>
                  <thead><tr><th>{t('Activity')}</th><th>{t('When')}</th><th>{t('Joined')}</th><th>{t('Price')}</th><th>{t('Status')}</th><th /></tr></thead>
                  <tbody>{[...s.activities].sort(waitingFirst('status')).map((a) => (
                    <tr key={a.id}>
                      <td>
                        <strong>{a.title}</strong> <span className="muted small">{t(`kind ${a.kind}`)}</span>
                        <div className="small">{a.about}</div>
                        <div className="muted small">
                          {group.get(a.group_id)?.name} · {town(a.town)} · {a.meeting_point}
                          {a.difficulty && <> · {t(a.difficulty)}</>}{a.distance_km && <> · <bdi>{a.distance_km} km</bdi></>}{a.min_age && <> · <bdi>{a.min_age}+</bdi></>}
                        </div>
                        {(a.cancel_reason || a.review_note) && <div className="muted small">{t('Note')}: {a.cancel_reason ?? a.review_note}</div>}
                      </td>
                      <td className="nowrap">{fmtDateTime(a.starts_at)}</td>
                      <td className="nowrap">{taken(a.id)} / {a.capacity}</td>
                      <td className="nowrap">{Number(a.price_fils) === 0 ? t('Free') : jod(a.price_fils)}</td>
                      <td><StatusPill status={a.status} /></td>
                      <td>{new Date(a.starts_at) > new Date() && <Buttons status={a.status}
                        approve={() => d.approve('review_activity', { p_activity: a.id }, t('Activity approved'))}
                        reject={() => void d.refuse('review_activity', { p_activity: a.id }, 'rejected', a.title)} />}</td>
                    </tr>
                  ))}</tbody>
                </table>
              )}
            </Card>
          </>
        );
      }}
    </Service>
  );
}

export function FoodAndRides() {
  const d = useDecide();
  return (
    <Service title={t('Cooks & rides')} sub={t('Cooks and drivers are approved in the verification queue. Every ride offer is checked here before travellers see it. Payment is direct between the traveller and the provider.')}>
      {(s, name) => (
        <>
          <Card title={t('Ride offers')}>
            {s.rideOffers.length === 0 ? <Empty text={t('No ride offers yet.')} /> : (
              <table>
                <thead><tr><th>{t('Route')}</th><th>{t('Provider')}</th><th>{t('Seats')}</th><th>{t('Price')}</th><th>{t('Status')}</th><th /></tr></thead>
                <tbody>{[...s.rideOffers].sort(waitingFirst('review_status')).map((o) => (
                  <tr key={o.id}>
                    <td>{town(o.from_town)} → {town(o.to_town)}<div className="muted small">{String(o.hour).padStart(2, '0')}:00 · {t(o.vehicle)}{o.pickup && <> · {o.pickup}</>}{o.includes && <> · {o.includes}</>}</div>{o.review_note && <div className="muted small">{t('Note')}: {o.review_note}</div>}</td>
                    <td><a href={`#provider-${o.provider_id}`}>{name(o.provider_id)}</a></td>
                    <td>{o.seats}</td>
                    <td className="nowrap">{jod(o.price_fils)} <span className="muted small">{o.per_person ? t('per person') : t('whole car')}</span></td>
                    <td><StatusPill status={o.review_status} />{o.paused && <div className="muted small">{t('Paused by the provider')}</div>}</td>
                    <td><Buttons status={o.review_status}
                      approve={() => d.approve('review_ride_offer', { p_offer: o.id }, t('Ride offer approved'))}
                      reject={() => void d.refuse('review_ride_offer', { p_offer: o.id }, 'rejected', `${town(o.from_town)} → ${town(o.to_town)}`)} /></td>
                  </tr>
                ))}</tbody>
              </table>
            )}
          </Card>
          <Card title={t('Ride requests')}>
            {s.rideRequests.length === 0 ? <Empty text={t('No ride requests yet.')} /> : (
              <table>
                <thead><tr><th>{t('Route')}</th><th>{t('When')}</th><th>{t('Traveller')}</th><th>{t('Provider')}</th><th>{t('Price')}</th><th>{t('Status')}</th></tr></thead>
                <tbody>{s.rideRequests.map((r) => (
                  <tr key={r.id}><td>{town(r.from_town)} → {town(r.to_town)}</td><td className="nowrap">{fmtDateTime(r.starts_at)}</td><td>{name(r.user_id)} · {r.people}</td><td>{name(r.provider_id)}</td><td className="nowrap">{jod(r.price_fils)}</td><td>{t(`state ${r.status}`)}{r.reason && <div className="muted small">{r.reason}</div>}</td></tr>
                ))}</tbody>
              </table>
            )}
          </Card>
          <Card title={t('Home kitchens')}>
            {s.kitchens.length === 0 ? <Empty text={t('No kitchens yet.')} /> : (
              <table>
                <thead><tr><th>{t('Cook')}</th><th>{t('Town')}</th><th>{t('Dishes')}</th></tr></thead>
                <tbody>{s.kitchens.map((k) => (
                  <tr key={k.cook_id}><td><a href={`#provider-${k.cook_id}`}>{name(k.cook_id)}</a>{k.words && <div className="muted small">{k.words}</div>}</td><td>{town(k.town)}</td><td>{s.dishes.filter((x) => x.cook_id === k.cook_id).map((x) => `${x.name} (${jod(x.price_fils)})`).join(' · ') || '—'}</td></tr>
                ))}</tbody>
              </table>
            )}
          </Card>
          <Card title={t('Food orders')}>
            {s.foodOrders.length === 0 ? <Empty text={t('No food orders yet.')} /> : (
              <table>
                <thead><tr><th>{t('Order')}</th><th>{t('Delivery')}</th><th>{t('Traveller')}</th><th>{t('Cook')}</th><th>{t('Total')}</th><th>{t('Status')}</th></tr></thead>
                <tbody>{s.foodOrders.map((o) => (
                  <tr key={o.id}><td className="nowrap">{o.number}</td><td className="nowrap">{fmtDateTime(o.deliver_at)}</td><td>{name(o.user_id)}</td><td>{name(o.cook_id)}</td><td className="nowrap">{jod(Number(o.food_fils) + Number(o.delivery_fils))}</td><td>{t(`state ${o.status}`)}{o.reason && <div className="muted small">{o.reason}</div>}</td></tr>
                ))}</tbody>
              </table>
            )}
          </Card>
        </>
      )}
    </Service>
  );
}

export function Reports() {
  const { run } = useFeedback();
  const [answers, setAnswers] = useState<Record<string, string>>({});
  return (
    <Service title={t('Problem reports')} sub={t('Sent about an activity, a food order, a ride or an experience request. Your answer goes to the person who reported it, as a notification.')}>
      {(s, name) => {
        const about = (r: Row) => {
          if (r.kind === 'activity') { const a = s.activities.find((x) => x.id === r.ref_id); return a ? `${a.title} · ${s.groups.find((g) => g.id === a.group_id)?.name ?? ''}` : '—'; }
          if (r.kind === 'food') { const o = s.foodOrders.find((x) => x.id === r.ref_id); return o ? `${o.number} · ${name(o.cook_id)}` : '—'; }
          if (r.kind === 'experience') { const x = s.experiences?.find((y) => y.id === r.ref_id); return x ? `${town(x.town)} · ${fmtDate(x.day)} · ${name(x.user_id)}` : '—'; }
          const q = s.rideRequests.find((x) => x.id === r.ref_id);
          return q ? `${town(q.from_town)} → ${town(q.to_town)} · ${name(q.provider_id)}` : '—';
        };
        const open = s.reports.filter((r) => r.status === 'open');
        const closed = s.reports.filter((r) => r.status !== 'open');
        return (
          <>
            {open.length === 0 && <Card><Empty text={t('No open reports.')} /></Card>}
            {open.map((r) => (
              <Card key={r.id} title={`${t(`report ${r.kind}`)} · ${about(r)}`} right={<StatusPill status="open" />}>
                <p>{r.body}</p>
                <p className="muted small">{name(r.user_id)} · {fmtDateTime(r.created_at)}</p>
                <textarea aria-label={t('Answer')} placeholder={t('Answer (sent to the traveller)')} maxLength={500} value={answers[r.id] ?? ''} onChange={(e) => setAnswers((x) => ({ ...x, [r.id]: e.target.value }))} />
                <div className="row end">
                  <button className="btn btn-primary" disabled={(answers[r.id] ?? '').trim().length < 3} onClick={() => run(() => api.callService!('close_service_report', { p_report: r.id, p_answer: answers[r.id].trim() }), t('Answered and closed'))}>{t('Answer and close')}</button>
                </div>
              </Card>
            ))}
            {closed.length > 0 && (
              <Card title={t('Closed')}>
                <table>
                  <thead><tr><th>{t('About')}</th><th>{t('Problem')}</th><th>{t('Answer')}</th></tr></thead>
                  <tbody>{closed.map((r) => <tr key={r.id}><td>{about(r)}</td><td>{r.body}</td><td>{r.answer}</td></tr>)}</tbody>
                </table>
              </Card>
            )}
          </>
        );
      }}
    </Service>
  );
}

/** A partner reads out or scans the code of a traveller; the team checks it here and marks it as used once. */
function VoucherDesk() {
  const { run, confirm } = useFeedback();
  const [code, setCode] = useState('');
  const [found, setFound] = useState<VoucherCheck | null>(null);
  const look = (use: boolean) => run(async () => setFound(await api.checkVoucher!(use ? found!.code! : code, use)), use ? t('Marked as used') : t('Code checked'));
  const use = async () => {
    const yes = await confirm({ title: t('Mark this reward as used?'), body: t('Do this when the partner gave the reward. It cannot be undone.'), confirmLabel: t('Mark as used') });
    if (yes !== null) look(true);
  };
  const words: Record<VoucherCheck['result'], string> = { ready: 'Good to use', used_now: 'Marked as used', used: 'Already used', ended: 'No longer valid', unknown: 'No reward has this code' };
  return (
    <Card title={t('Check a reward code')}>
      <form className="row" onSubmit={(e) => { e.preventDefault(); look(false); }}>
        <input aria-label={t('Reward code')} placeholder={t('Reward code')} dir="ltr" maxLength={40} value={code} onChange={(e) => { setCode(e.target.value); setFound(null); }} />
        <button className="btn btn-primary" disabled={code.trim().length < 4}>{t('Check')}</button>
      </form>
      {found && (
        <div className="row" role="status">
          <span className={`pill ${found.result === 'ready' || found.result === 'used_now' ? 'pill-ok' : 'pill-bad'}`}>{t(words[found.result])}</span>
          {found.title_en && <span><strong>{getLang() === 'ar' ? found.title_ar : found.title_en}</strong> · {getLang() === 'ar' ? found.partner_ar : found.partner_en}{found.until && <span className="muted small"> · {t('Valid until')} {fmtDateTime(found.until)}</span>}{found.used_at && <span className="muted small"> · {t('Used')} {fmtDateTime(found.used_at)}</span>}</span>}
          {found.result === 'ready' && <button className="btn btn-secondary btn-sm" onClick={() => void use()}>{t('Mark as used')}</button>}
        </div>
      )}
    </Card>
  );
}

const BLANK: Row = { category: 'restaurants', kind: 'discount', cost: 300, level: 1, title_en: '', title_ar: '', partner_en: '', partner_ar: '', use_en: '', use_ar: '', days: 30, stock: null, active: true };
const LEVELS = ['Bronze', 'Silver', 'Gold'];

export function Rewards() {
  const { run } = useFeedback();
  const [edit, setEdit] = useState<Row | null>(null);
  const set = (k: string, v: unknown) => setEdit((x) => ({ ...x!, [k]: v }));
  const text = (k: string, label: string, max: number, dir?: 'rtl') => (
    <label className="field">{label}<input dir={dir} maxLength={max} value={edit![k]} onChange={(e) => set(k, e.target.value)} /></label>
  );
  const number = (k: string, label: string, min: number, max: number) => (
    <label className="field">{label}<input type="number" min={min} max={max} value={edit![k] ?? ''} onChange={(e) => set(k, e.target.value === '' ? null : Number(e.target.value))} /></label>
  );
  const ready = edit && ['title_en', 'title_ar', 'use_en', 'use_ar'].every((k) => edit[k].trim().length >= 3) && ['partner_en', 'partner_ar'].every((k) => edit[k].trim().length >= 2)
    && edit.cost >= 10 && edit.cost <= 10000 && edit.days >= 1 && edit.days <= 365 && (edit.stock === null || edit.stock >= 0);
  const save = (r: Row, done: string) => {
    const { id, ...p } = r;
    return run(async () => { await api.callService!('save_reward', { p_id: id ?? null, p }); setEdit(null); }, done);
  };
  return (
    <Service title={t('Rewards')} sub={t('What travellers can take with their points. Add a reward only after a real partner agreed to it in writing.')}>
      {(s) => (
        <>
          {api.checkVoucher && <VoucherDesk />}
          {!edit && <div className="row end"><button className="btn btn-primary" onClick={() => setEdit(BLANK)}>{t('Add a reward')}</button></div>}
          {edit && (
            <Card title={edit.id ? t('Change the reward') : t('Add a reward')}>
              <div className="form-grid">
                {text('title_en', t('Title in English'), 80)}{text('title_ar', t('Title in Arabic'), 80, 'rtl')}
                {text('partner_en', t('Partner in English'), 80)}{text('partner_ar', t('Partner in Arabic'), 80, 'rtl')}
                {text('use_en', t('How to use it, in English'), 200)}{text('use_ar', t('How to use it, in Arabic'), 200, 'rtl')}
                <label className="field">{t('Category')}<select value={edit.category} onChange={(e) => set('category', e.target.value)}>{['restaurants', 'rides', 'trips', 'gifts'].map((k) => <option key={k} value={k}>{t(`reward ${k}`)}</option>)}</select></label>
                <label className="field">{t('Kind')}<select value={edit.kind} onChange={(e) => set('kind', e.target.value)}>{['voucher', 'code', 'discount', 'gift'].map((k) => <option key={k} value={k}>{t(`reward ${k}`)}</option>)}</select></label>
                <label className="field">{t('From level')}<select value={edit.level} onChange={(e) => set('level', Number(e.target.value))}>{LEVELS.map((l, i) => <option key={l} value={i + 1}>{t(l)}</option>)}</select></label>
                {number('cost', t('Points'), 10, 10000)}{number('days', t('Valid for (days)'), 1, 365)}{number('stock', t('How many (empty = no limit)'), 0, 100000)}
              </div>
              <div className="row end">
                <button className="btn btn-secondary" onClick={() => setEdit(null)}>{t('Cancel')}</button>
                <button className="btn btn-primary" disabled={!ready} onClick={() => save(edit, t('Reward saved'))}>{t('Save')}</button>
              </div>
            </Card>
          )}
          <Card>
            {s.rewards.length === 0 ? <Empty text={t('No rewards yet. The app tells travellers that partners are still being added.')} /> : (
              <table>
                <thead><tr><th>{t('Reward')}</th><th>{t('Points')}</th><th>{t('From level')}</th><th>{t('Left')}</th><th>{t('Taken')}</th><th>{t('Used')}</th><th /></tr></thead>
                <tbody>{s.rewards.map((r) => {
                  const taken = s.vouchers.filter((v) => v.reward_id === r.id);
                  return (
                    <tr key={r.id}>
                      <td><strong>{r.title_en}</strong> · <bdi>{r.title_ar}</bdi><div className="muted small">{r.partner_en}{!r.active && <> · {t('Hidden from the app')}</>}</div></td>
                      <td>{r.cost}</td><td>{t(LEVELS[r.level - 1])}</td><td>{r.stock ?? t('No limit')}</td><td>{taken.length}</td><td>{taken.filter((v) => v.used_at).length}</td>
                      <td className="right"><div className="row end">
                        <button className="btn btn-secondary btn-sm" onClick={() => setEdit({ ...Object.fromEntries(Object.keys(BLANK).map((k) => [k, r[k]])), id: r.id })}>{t('Change')}</button>
                        <button className="btn btn-ghost btn-sm" onClick={() => save({ ...Object.fromEntries(Object.keys(BLANK).map((k) => [k, r[k]])), id: r.id, active: !r.active }, t('Reward saved'))}>{r.active ? t('Hide') : t('Show')}</button>
                      </div></td>
                    </tr>
                  );
                })}</tbody>
              </table>
            )}
          </Card>
        </>
      )}
    </Service>
  );
}
