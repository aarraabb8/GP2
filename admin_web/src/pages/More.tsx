import { useState } from 'react';
import { api, currentPolicy, todayIso, useAdminState, useCan } from '../data/api';
import type { CancellationTier, DisputeOutcome, SuggestionStatus } from '../data/types';
import { adminName, Card, DemoTag, Empty, ExportButton, fmtDate, fmtDateTime, Icon, PageHeader, RoleNote, statusLabel, StatusPill, useFeedback } from '../components/ui';
import { t } from '../i18n';

const OUTCOMES: DisputeOutcome[] = ['full_refund', 'partial_refund', 'no_refund', 'no_action'];

export function Disputes() {
  const { disputes, bookings, mode } = useAdminState();
  const allowed = useCan('resolve_disputes');
  const { run } = useFeedback();
  const [draft, setDraft] = useState<Record<string, { outcome?: DisputeOutcome; note: string; percent?: number }>>({});
  // The server's resolve_complaint has no "no action" outcome.
  const outcomes = mode === 'live' ? OUTCOMES.filter((o) => o !== 'no_action') : OUTCOMES;
  const open = disputes.filter((d) => d.status === 'open');
  const closed = disputes.filter((d) => d.status === 'resolved');
  return (
    <>
      <PageHeader title={t('Disputes')} sub={t('Opened by a tourist or a provider about a booking. Refund outcomes are recorded now and paid out only once a payment provider is connected.')} />
      <RoleNote allowed={allowed} />
      {open.length === 0 && <Card><Empty text={t('No open disputes.')} /></Card>}
      {open.map((d) => {
        const b = bookings.find((x) => x.id === d.bookingId);
        const v = draft[d.id] ?? { note: '' };
        return (
          <Card key={d.id} title={t('Dispute on {ref}', { ref: b?.ref ?? d.bookingId })} right={<><StatusPill status={d.status} />{d.isDemo && <DemoTag />}</>}>
            <p>{d.summary}</p>
            <p className="muted small">{t('Opened by the {who} on {date}', { who: t(d.openedBy), date: fmtDate(d.openedAt) })} · <a href={`#booking-${d.bookingId}`}>{t('Open booking')} {b?.ref}</a> · {b?.seats} {t('seats')} · JOD {b?.grossJod}</p>
            <div className="row" role="radiogroup" aria-label={t('Outcome')}>
              {outcomes.map((k) => (
                <button key={k} role="radio" aria-checked={v.outcome === k} disabled={!allowed} className={`chip ${v.outcome === k ? 'chip-on' : ''}`} onClick={() => setDraft((x) => ({ ...x, [d.id]: { ...v, outcome: k } }))}>{statusLabel(k)}</button>
              ))}
            </div>
            {v.outcome === 'partial_refund' && mode === 'live' && (
              <label className="row small">{t('Refund percent')}
                <input type="number" min={1} max={99} style={{ width: 90 }} disabled={!allowed} value={v.percent ?? ''} onChange={(e) => setDraft((x) => ({ ...x, [d.id]: { ...v, percent: e.target.value ? Number(e.target.value) : undefined } }))} />
              </label>
            )}
            <textarea aria-label={t('Resolution note')} disabled={!allowed} placeholder={mode === 'live' ? t('Resolution note (sent to the tourist)') : t('Resolution note (sent to both sides)')} value={v.note} onChange={(e) => setDraft((x) => ({ ...x, [d.id]: { ...v, note: e.target.value } }))} />
            <div className="row end">
              <button className="btn btn-primary" disabled={!allowed || !v.outcome || !v.note.trim() || (v.outcome === 'partial_refund' && mode === 'live' && !v.percent)} onClick={() => v.outcome && run(() => api.resolveDispute(d.id, v.outcome!, v.note, v.percent), mode === 'live' ? t('Dispute resolved. The tourist gets a notification with your note.') : t('Dispute resolved — both sides have a message queued'))}>{t('Resolve dispute')}</button>
            </div>
          </Card>
        );
      })}
      {closed.length > 0 && (
        <Card title={t('Resolved')}>
          <table>
            <thead><tr><th>{t('Booking')}</th><th>{t('Outcome')}</th><th>{t('Note')}</th></tr></thead>
            <tbody>{closed.map((d) => <tr key={d.id}><td><a href={`#booking-${d.bookingId}`}>{bookings.find((b) => b.id === d.bookingId)?.ref}</a></td><td>{statusLabel(d.outcome ?? '')}</td><td>{d.resolutionNote}</td></tr>)}</tbody>
          </table>
        </Card>
      )}
    </>
  );
}

export function Reviews() {
  const { reviews, providers, bookings, mode } = useAdminState();
  const allowed = useCan('moderate_reviews');
  const { run, confirm } = useFeedback();
  const [onlyReported, setOnlyReported] = useState(true);
  const rows = reviews.filter((r) => !onlyReported || r.reported);
  const hide = async (id: string) => {
    const reason = await confirm({ title: t('Hide this review?'), body: mode === 'live' ? t('It stops showing on the guide profile and the rating is recalculated. The author gets a notification that it was removed; the reason stays with the admins.') : t('It stops showing on the provider profile. The author is told the reason.'), confirmLabel: t('Hide review'), danger: true, needReason: true });
    if (reason !== null) run(() => api.setReviewHidden(id, true, reason), t('Review hidden'));
  };
  return (
    <>
      <PageHeader title={t('Review moderation')} sub={t('Only tourists with a completed booking can review. Hide a review only for a rule break (abuse, personal data, off-topic) — never for being negative.')} />
      <RoleNote allowed={allowed} />
      <div className="row filters">
        <button className={`chip ${onlyReported ? 'chip-on' : ''}`} onClick={() => setOnlyReported(true)}>{t('Reported')} ({reviews.filter((r) => r.reported).length})</button>
        <button className={`chip ${!onlyReported ? 'chip-on' : ''}`} onClick={() => setOnlyReported(false)}>{t('All')} ({reviews.length})</button>
      </div>
      <Card>
        {rows.length === 0 ? <Empty text={t('Nothing reported.')} /> : (
          <table>
            <thead><tr><th>{t('Rating')}</th><th>{t('Review')}</th><th>{t('Provider')}</th><th>{t('Booking')}</th><th>{t('Date')}</th><th>{t('Status')}</th><th /></tr></thead>
            <tbody>{rows.map((r) => (
              <tr key={r.id}>
                <td className="nowrap"><span className="stars" aria-label={`${r.rating} / 5`}>{'★'.repeat(r.rating)}<span className="muted">{'★'.repeat(5 - r.rating)}</span></span></td>
                <td>{r.text} {r.isDemo && <DemoTag />}{r.reported && <span className="pill pill-warn gap-l">{t('reported')}</span>}{r.hiddenReason && <div className="muted small">{t('Hidden')}: {r.hiddenReason}</div>}</td>
                <td><a href={`#provider-${r.providerId}`}>{providers.find((p) => p.id === r.providerId)?.displayName}</a></td>
                <td><a href={`#booking-${r.bookingId}`}>{bookings.find((b) => b.id === r.bookingId)?.ref}</a></td>
                <td className="nowrap">{fmtDate(r.createdAt)}</td>
                <td><StatusPill status={r.status} /></td>
                <td className="right">
                  {r.status === 'visible'
                    ? <button className="btn btn-danger btn-sm" disabled={!allowed} onClick={() => hide(r.id)}>{t('Hide')}</button>
                    : <button className="btn btn-secondary btn-sm" disabled={!allowed} onClick={() => run(() => api.setReviewHidden(r.id, false), t('Review restored'))}>{t('Restore')}</button>}
                </td>
              </tr>
            ))}</tbody>
          </table>
        )}
      </Card>
    </>
  );
}

export function FeedbackPage() {
  const { feedback, suggestions } = useAdminState();
  const allowed = useCan('feedback');
  const { run } = useFeedback();
  return (
    <>
      <PageHeader title={t('App feedback')} sub={t('Suggestions and problems sent from the tourist, guide and partner apps.')}
        right={<ExportButton kind="feedback" header={['from', 'area', 'message', 'date', 'status', 'demo']} rows={() => feedback.map((f) => [f.from, f.area, f.text, f.createdAt, f.status, f.isDemo])} />} />
      <RoleNote allowed={allowed} />
      <Card>
        {feedback.length === 0 ? <Empty text={t('No feedback yet.')} /> : (
          <table>
            <thead><tr><th>{t('From')}</th><th>{t('Area')}</th><th>{t('Message')}</th><th>{t('Date')}</th><th>{t('Status')}</th><th /></tr></thead>
            <tbody>{feedback.map((f) => (
              <tr key={f.id}>
                <td>{f.from} {f.isDemo && <DemoTag />}</td><td>{t(f.area)}</td><td>{f.text}</td><td className="nowrap">{fmtDate(f.createdAt)}</td><td><StatusPill status={f.status} /></td>
                <td className="right">{f.status === 'new'
                  ? <button className="btn btn-secondary btn-sm" disabled={!allowed} onClick={() => run(() => api.setFeedbackDone(f.id, true), t('Marked as done'))}><Icon name="check" size={14} /> {t('Done')}</button>
                  : <button className="btn btn-ghost btn-sm" disabled={!allowed} onClick={() => run(() => api.setFeedbackDone(f.id, false), t('Reopened'))}>{t('Reopen')}</button>}</td>
              </tr>
            ))}</tbody>
          </table>
        )}
      </Card>
      {suggestions && <SuggestedPlaces />}
    </>
  );
}

const SUGGESTION_LABEL: Record<SuggestionStatus, string> = {
  submitted: 'New', under_review: 'Under review', info_needed: 'More details needed', approved: 'Approved', rejected: 'Not accepted',
};

/** Places travellers sent from Account → Suggest a place. The answer shows in their "My suggestions". */
function SuggestedPlaces() {
  const { suggestions = [] } = useAdminState();
  const allowed = useCan('places');
  const { run } = useFeedback();
  const [notes, setNotes] = useState<Record<string, string>>({});
  const answer = (id: string, status: SuggestionStatus, note?: string) => run(() => api.reviewSuggestion!(id, status, note), t('Suggestion updated'));
  return (
    <Card title={t('Suggested places')}>
      <p className="muted small">{t('Approving tells the traveller the place was accepted. It does not add the place to the app: that needs a checked record in the catalogue.')}</p>
      {suggestions.length === 0 ? <Empty text={t('No suggested places yet.')} /> : (
        <table>
          <thead><tr><th>{t('Place')}</th><th>{t('Description')}</th><th>{t('From')}</th><th>{t('Date')}</th><th>{t('Status')}</th><th>{t('Answer')}</th></tr></thead>
          <tbody>{suggestions.map((s) => {
            const note = notes[s.id] ?? s.reviewNote ?? '';
            return (
              <tr key={s.id}>
                <td><strong>{s.name}</strong><br /><span className="muted small">{s.area}</span></td>
                <td>{s.description}{s.story && <><br /><span className="muted small">{s.story}</span></>}</td>
                <td>{s.from}<br /><span className="muted small">{s.contactEmail}</span></td>
                <td className="nowrap">{fmtDate(s.createdAt)}</td>
                <td className="nowrap">{t(SUGGESTION_LABEL[s.status])}</td>
                <td>
                  <textarea rows={2} aria-label={t('Note to the traveller')} placeholder={t('Note to the traveller')} value={note} disabled={!allowed} onChange={(e) => setNotes({ ...notes, [s.id]: e.target.value })} />
                  <div className="row">
                    <button className="btn btn-secondary btn-sm" disabled={!allowed || s.status === 'approved'} onClick={() => answer(s.id, 'approved', note)}>{t('Approve')}</button>
                    <button className="btn btn-ghost btn-sm" disabled={!allowed || !note.trim()} onClick={() => answer(s.id, 'info_needed', note)}>{t('Ask for details')}</button>
                    <button className="btn btn-ghost btn-sm" disabled={!allowed || !note.trim()} onClick={() => answer(s.id, 'rejected', note)}>{t('Reject')}</button>
                  </div>
                </td>
              </tr>
            );
          })}</tbody>
        </table>
      )}
    </Card>
  );
}

export function Places() {
  const { places } = useAdminState();
  const allowed = useCan('places');
  const { run } = useFeedback();
  const [town, setTown] = useState('all');
  const towns = ['all', ...Array.from(new Set(places.map((p) => p.town)))];
  const rows = places.filter((p) => town === 'all' || p.town === town);
  return (
    <>
      <PageHeader title={t('Places & sources')} sub={t('The real restaurant catalogue used by the app (22 records). Every record lists its sources and the date they were last checked. Re-check every 3 months.')}
        right={<ExportButton kind="places" header={['id', 'name', 'town', 'sources', 'checked_on', 'needs_recheck']} rows={() => rows.map((p) => [p.id, p.name, p.town, p.sources.map((x) => x.url).join(' | '), p.checkedOn, p.needsRecheck])} />} />
      <RoleNote allowed={allowed} />
      <div className="row filters">{towns.map((tw) => <button key={tw} className={`chip ${town === tw ? 'chip-on' : ''}`} onClick={() => setTown(tw)}>{tw === 'all' ? t('all') : tw}</button>)}</div>
      <Card>
        <table>
          <thead><tr><th>{t('Place')}</th><th>{t('Town')}</th><th>{t('Sources')}</th><th>{t('Checked')}</th><th /></tr></thead>
          <tbody>{rows.map((p) => (
            <tr key={p.id}>
              <td><strong>{p.name}</strong>{p.needsRecheck && <span className="pill pill-warn gap-l">{t('re-check')}</span>}</td>
              <td>{p.town}</td>
              <td>{p.sources.map((s, i) => <a key={i} className="src" href={s.url} target="_blank" rel="noreferrer">{s.title}</a>)}</td>
              <td className="nowrap">{fmtDate(p.checkedOn)}</td>
              <td className="right nowrap">
                {p.checkedOn !== todayIso() && <button className="btn btn-secondary btn-sm" disabled={!allowed} onClick={() => run(() => api.markPlaceChecked(p.id), t('Marked as checked today'))}>{t('Mark checked')}</button>}
                {!p.needsRecheck && <button className="btn btn-ghost btn-sm" disabled={!allowed} onClick={() => run(() => api.flagPlaceRecheck(p.id), t('Flagged for re-check'))}>{t('Flag')}</button>}
              </td>
            </tr>
          ))}</tbody>
        </table>
      </Card>
    </>
  );
}

/** Last recorded result of `flutter test test/planner_engine_test.dart` (10 Dec 2026). */
const EVAL = { ranOn: '2026-12-10', engineCases: 98, engineHardPassed: 98, softPassed: 18, softTotal: 18, parserCases: 10 };

export function AiEvaluation() {
  return (
    <>
      <PageHeader title={t('Trip planner · evaluation')} sub={t('The Plan tab uses a rule-based planning engine. No AI language model is connected yet, so no AI-generated plans or costs exist to review.')} />
      <div className="tiles">
        <div className="tile"><span className="tile-n">{EVAL.engineHardPassed}/{EVAL.engineCases}</span><span className="tile-l">{t('Engine cases passing every hard rule')}</span></div>
        <div className="tile"><span className="tile-n">{EVAL.softPassed}/{EVAL.softTotal}</span><span className="tile-l">{t('Soft expectations met')}</span></div>
        <div className="tile"><span className="tile-n">{EVAL.parserCases}</span><span className="tile-l">{t('Cases waiting for the LLM layer')}</span></div>
        <div className="tile"><span className="tile-n">0</span><span className="tile-l">{t('AI cost so far (no model connected)')}</span></div>
      </div>
      <Card title={t('What the hard rules check')}>
        <ul className="plain">
          <li>{t('No overlapping times; correct number of days and dates')}</li>
          <li>{t('Daily driving within the traveller’s limit')}</li>
          <li>{t('Only real catalogue places, restaurants and approved listings')}</li>
          <li>{t('No invented meal prices; every cost says where it came from')}</li>
          <li>{t('Allergies, age limits and seats respected; budget kept or the overage disclosed')}</li>
          <li>{t('Commission never changes ranking')}</li>
        </ul>
        <p className="muted small">{t('Recorded from flutter test on {date}.', { date: fmtDate(EVAL.ranOn) })} <code>data/eval/planner_eval_cases.json</code></p>
      </Card>
    </>
  );
}

/* ───────────── Settings: commission + versioned cancellation policy ───────────── */

function PolicyEditor() {
  const s = useAdminState();
  const allowed = useCan('policy');
  const { run, confirm } = useFeedback();
  const cur = currentPolicy(s);
  const [tiers, setTiers] = useState<CancellationTier[] | null>(null);
  const [note, setNote] = useState('');
  const editing = tiers !== null;
  const set = (i: number, patch: Partial<CancellationTier>) => setTiers((x) => x!.map((tier, j) => (j === i ? { ...tier, ...patch } : tier)));
  const publish = async () => {
    const ok = await confirm({ title: t('Publish policy v{n}?', { n: cur.version + 1 }), body: t('New bookings use it from today. Existing bookings keep the version they were booked under. All approved providers get a message.'), confirmLabel: t('Publish') });
    if (ok !== null && run(() => api.publishPolicy(tiers!, note), t('Policy v{n} published', { n: cur.version + 1 }))) { setTiers(null); setNote(''); }
  };
  return (
    <Card title={t('Cancellation policy v{n} (shown before booking)', { n: cur.version })} className="side"
      right={!editing && <button className="btn btn-secondary btn-sm" disabled={!allowed} onClick={() => setTiers(structuredClone(cur.tiers))}>{t('Edit')}</button>}>
      {!editing ? (
        <>
          <table><tbody>{cur.tiers.map((c) => <tr key={c.label}><td>{tierLabel(t, c.label)}</td><td className="right nowrap">{c.refundPercent}% {t('refund')}</td></tr>)}</tbody></table>
          <p className="muted small">{t('In force since {date}.', { date: fmtDate(cur.effectiveFrom) })} {t(cur.note)}</p>
        </>
      ) : (
        <>
          {tiers.map((tier, i) => (
            <div className="row tier" key={i}>
              <input className="grow-input" aria-label={t('Tier label')} value={tier.label} onChange={(e) => set(i, { label: e.target.value })} />
              <input type="number" aria-label={t('Refund %')} min={0} max={100} step={5} value={tier.refundPercent} onChange={(e) => set(i, { refundPercent: Number(e.target.value) })} />
              <span className="muted small">%</span>
              <button className="btn btn-ghost btn-sm" aria-label={t('Remove tier')} disabled={tiers.length === 1} onClick={() => setTiers((x) => x!.filter((_, j) => j !== i))}><Icon name="x" size={14} /></button>
            </div>
          ))}
          <button className="btn btn-ghost btn-sm" onClick={() => setTiers((x) => [...x!, { label: '', refundPercent: 0 }])}>+ {t('Add tier')}</button>
          <textarea aria-label={t('What changed')} placeholder={t('What changed and why (providers see this)')} value={note} onChange={(e) => setNote(e.target.value)} />
          <div className="row end">
            <button className="btn btn-secondary btn-sm" onClick={() => { setTiers(null); setNote(''); }}>{t('Cancel')}</button>
            <button className="btn btn-primary btn-sm" disabled={!note.trim()} onClick={publish}>{t('Publish as v{n}', { n: cur.version + 1 })}</button>
          </div>
        </>
      )}
    </Card>
  );
}

/** "48+ hours before" comes from the server's own numbers, so it is translated by pattern. */
const tierLabel = (t: (s: string, v?: Record<string, string | number>) => string, label: string) => {
  const m = /^(\d+)\+ hours before$/.exec(label);
  return m ? t('{n}+ hours before', { n: m[1] }) : t(label);
};

/** app_settings on the live server, changed only through update_setting (checked and audited there). */
function ServerSettings() {
  const s = useAdminState();
  const allowed = useCan('policy');
  const { run, confirm } = useFeedback();
  const [vals, setVals] = useState<Record<string, string>>({});
  const list = s.appSettings ?? [];
  const groups = [...new Set(list.map((x) => x.category))];
  const save = async (key: string, current: number) => {
    const next = Number(vals[key]);
    const ok = await confirm({ title: t('Change {k}?', { k: key }), body: t('From {a} to {b}. The server checks the allowed range and records the change in the audit log.', { a: current, b: next }), confirmLabel: t('Save') });
    if (ok !== null && run(() => api.updateSetting!(key, next), t('Setting saved'))) setVals((v) => ({ ...v, [key]: '' }));
  };
  return (
    <Card title={t('Server settings')}>
      {list.length === 0 ? <Empty text={t('No settings were loaded from the server.')} /> : (
        <table>
          <thead><tr><th>{t('Setting')}</th><th>{t('Group')}</th><th className="right">{t('Value')}</th><th>{t('Allowed')}</th><th>{t('New value')}</th><th /></tr></thead>
          <tbody>{groups.flatMap((g) => list.filter((x) => x.category === g)).map((x) => (
            <tr key={x.key}>
              <td><code>{x.key}</code>{x.description && <div className="muted small">{x.description}</div>}</td>
              <td>{x.category}</td>
              <td className="right">{x.value}</td>
              <td className="nowrap small">{x.min ?? '—'} – {x.max ?? '—'}{x.isInteger ? ` · ${t('whole number')}` : ''}</td>
              <td><input type="number" aria-label={t('New value')} min={x.min} max={x.max} step={x.isInteger ? 1 : 'any'} disabled={!allowed} value={vals[x.key] ?? ''} placeholder={String(x.value)} onChange={(e) => setVals((v) => ({ ...v, [x.key]: e.target.value }))} /></td>
              <td className="right"><button className="btn btn-primary btn-sm" disabled={!allowed || !vals[x.key]} onClick={() => save(x.key, x.value)}>{t('Save')}</button></td>
            </tr>
          ))}</tbody>
        </table>
      )}
      <p className="muted small">{t('Changing a ranking setting recalculates every guide ranking on the server.')}</p>
    </Card>
  );
}

export function Settings() {
  const s = useAdminState();
  const { rules, policies, bookings, admins } = s;
  const allowed = useCan('policy');
  const { run, confirm } = useFeedback();
  const [vals, setVals] = useState<Record<string, string>>({});
  const keyOf = (scope: string, key?: string) => `${scope}:${key ?? ''}`;
  const save = async (scope: 'default' | 'category' | 'provider', key: string | undefined, current: number) => {
    const pct = Number(vals[keyOf(scope, key)]);
    const ok = await confirm({ title: t('Change commission rate?'), body: t('From {a}% to {b}%. Applies to new bookings only; providers must be told before it takes effect.', { a: current / 100, b: pct }), confirmLabel: t('Change rate') });
    if (ok !== null && run(() => api.setCommissionRate(scope, key, Math.round(pct * 100)), t('Commission rate updated'))) setVals((v) => ({ ...v, [keyOf(scope, key)]: '' }));
  };
  return (
    <>
      <PageHeader title={t('Policy settings')} sub={t('Rates and rules the platform applies. Placeholder values until agreed with providers.')} />
      <RoleNote allowed={allowed} />
      <div className="cols">
        <Card title={t('Commission rates')} className="grow">
          <table>
            <thead><tr><th>{t('Applies to')}</th><th className="right">{t('Rate')}</th><th>{t('New rate (%)')}</th><th /></tr></thead>
            <tbody>{rules.map((r) => {
              const k = keyOf(r.scope, r.key);
              return (
                <tr key={k}>
                  <td>{r.scope === 'default' ? t('Default') : `${t(r.scope)}: ${t(r.key ?? '')}`}</td>
                  <td className="right">{r.rateBps / 100}%</td>
                  <td><input type="number" aria-label={t('New rate (%)')} min={0} max={30} step={0.5} disabled={!allowed} value={vals[k] ?? ''} onChange={(e) => setVals((v) => ({ ...v, [k]: e.target.value }))} placeholder={`${r.rateBps / 100}`} /></td>
                  <td className="right"><button className="btn btn-primary btn-sm" disabled={!allowed || !vals[k]} onClick={() => save(r.scope, r.key, r.rateBps)}>{t('Save')}</button></td>
                </tr>
              );
            })}</tbody>
          </table>
          <p className="muted small">{t('Tourists never pay a hidden fee; commission comes out of the provider’s price on completed bookings.')}</p>
        </Card>
        <PolicyEditor />
      </div>
      {s.mode === 'live' && <ServerSettings />}
      <Card title={t('Policy versions')}>
        <table>
          <thead><tr><th>{t('Version')}</th><th>{t('In force from')}</th><th>{t('Tiers')}</th><th>{t('Published by')}</th><th>{t('Note')}</th><th className="right">{t('Bookings on it')}</th></tr></thead>
          <tbody>{[...policies].reverse().map((v) => (
            <tr key={v.version}>
              <td><strong>v{v.version}</strong>{v.version === policies[policies.length - 1].version && <span className="pill pill-ok gap-l">{t('current')}</span>}</td>
              <td className="nowrap">{fmtDate(v.effectiveFrom)}</td>
              <td className="small">{v.tiers.map((tier) => `${tierLabel(t, tier.label)} ${tier.refundPercent}%`).join(' · ')}</td>
              <td className="nowrap">{adminName(v.publishedBy, admins)}</td>
              <td>{t(v.note)}</td>
              <td className="right">{bookings.filter((b) => b.policyVersion === v.version).length}</td>
            </tr>
          ))}</tbody>
        </table>
      </Card>
    </>
  );
}

/* ───────────── Notifications outbox ───────────── */

export function Notifications() {
  const { notices, mode } = useAdminState();
  const [kind, setKind] = useState<'all' | 'provider' | 'tourist' | 'all_providers'>('all');
  const rows = notices.filter((n) => kind === 'all' || n.toKind === kind);
  const link = (related: string) => {
    const [type, id] = related.split('/');
    return type === 'user' ? undefined : type === 'provider' ? `#provider-${id}` : type === 'booking' ? `#booking-${id}` : type === 'listing' ? '#listings' : type === 'review' ? '#reviews' : type === 'policy' ? '#settings' : undefined;
  };
  return (
    <>
      <PageHeader title={t('Notifications')} sub={mode === 'live' ? t('Messages admins sent from a provider or booking page. Each one is an in-app notification for that account; no email or SMS is sent. Approvals and rejections notify the applicant on their own and are not listed here.') : t('Messages created by admin actions (decisions, suspensions, disputes, reminders). They wait here: nothing is sent until a push, email or SMS service is connected on the backend.')}
        right={<ExportButton kind="notifications" header={['time', 'to_type', 'to', 'subject', 'body', 'related', 'status']} rows={() => rows.map((n) => [n.at, n.toKind, n.toLabel, n.subject, n.body, n.related, n.status])} />} />
      <div className="row filters">
        {(['all', 'provider', 'tourist', 'all_providers'] as const).map((k) => (
          <button key={k} className={`chip ${kind === k ? 'chip-on' : ''}`} onClick={() => setKind(k)}>{t(k === 'all' ? 'all' : k === 'all_providers' ? 'All providers' : `${k}s`)}</button>
        ))}
      </div>
      <Card>
        {rows.length === 0 ? <Empty text={mode === 'live' ? t('No messages sent yet. Open a provider or a booking to write one.') : t('No messages yet. Approve an application, resolve a dispute or send a licence reminder and the message appears here.')} /> : (
          <table>
            <thead><tr><th>{t('Time')}</th><th>{t('To')}</th><th>{t('Subject')}</th><th>{t('Message')}</th><th>{t('About')}</th><th>{t('Status')}</th></tr></thead>
            <tbody>{rows.map((n) => {
              const href = link(n.related);
              return (
                <tr key={n.id}>
                  <td className="nowrap">{fmtDateTime(n.at)}</td>
                  <td>{n.toLabel}<div className="muted small">{t(n.toKind === 'all_providers' ? 'All providers' : n.toKind)}</div></td>
                  <td><strong>{n.subject}</strong></td>
                  <td className="small">{n.body}</td>
                  <td className="nowrap">{href ? <a href={href}>{n.related}</a> : n.related}</td>
                  <td>{n.status === 'sent' ? <span className="pill pill-ok">{t('sent in the app')}</span> : <span className="pill pill-warn">{t('queued · not sent')}</span>}</td>
                </tr>
              );
            })}</tbody>
          </table>
        )}
      </Card>
    </>
  );
}
