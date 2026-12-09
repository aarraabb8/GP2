import { useState } from 'react';
import { api, todayIso, useAdminState } from '../data/api';
import type { DisputeOutcome } from '../data/types';
import { Card, DemoTag, Empty, fmtDate, Icon, PageHeader, StatusPill, useFeedback } from '../components/ui';

const OUTCOMES: [DisputeOutcome, string][] = [
  ['full_refund', 'Full refund'],
  ['partial_refund', 'Partial refund'],
  ['no_refund', 'No refund'],
  ['no_action', 'No action'],
];

export function Disputes() {
  const { disputes, bookings } = useAdminState();
  const { run } = useFeedback();
  const [draft, setDraft] = useState<Record<string, { outcome: DisputeOutcome; note: string }>>({});
  const open = disputes.filter((d) => d.status === 'open');
  const closed = disputes.filter((d) => d.status === 'resolved');
  return (
    <>
      <PageHeader title="Disputes" sub="Opened by a tourist or a provider about a booking. Refund outcomes are recorded now and paid out only once a payment provider is connected." />
      {open.length === 0 && <Card><Empty text="No open disputes." /></Card>}
      {open.map((d) => {
        const b = bookings.find((x) => x.id === d.bookingId);
        const v = draft[d.id] ?? { outcome: 'no_action' as DisputeOutcome, note: '' };
        return (
          <Card key={d.id} title={`Dispute on ${b?.ref ?? d.bookingId}`} right={<><StatusPill status={d.status} />{d.isDemo && <DemoTag />}</>}>
            <p>{d.summary}</p>
            <p className="muted small">Opened by the {d.openedBy} on {fmtDate(d.openedAt)} · booking {b?.ref} · {b?.seats} seats · JOD {b?.grossJod}</p>
            <div className="row">
              {OUTCOMES.map(([k, l]) => (
                <button key={k} className={`chip ${v.outcome === k ? 'chip-on' : ''}`} onClick={() => setDraft((x) => ({ ...x, [d.id]: { ...v, outcome: k } }))}>{l}</button>
              ))}
            </div>
            <textarea placeholder="Resolution note (sent to both sides)" value={v.note} onChange={(e) => setDraft((x) => ({ ...x, [d.id]: { ...v, note: e.target.value } }))} />
            <div className="row end">
              <button className="btn btn-primary" disabled={!v.note.trim()} onClick={() => run(() => api.resolveDispute(d.id, v.outcome, v.note), 'Dispute resolved')}>Resolve dispute</button>
            </div>
          </Card>
        );
      })}
      {closed.length > 0 && (
        <Card title="Resolved">
          <table>
            <thead><tr><th>Booking</th><th>Outcome</th><th>Note</th></tr></thead>
            <tbody>{closed.map((d) => <tr key={d.id}><td>{bookings.find((b) => b.id === d.bookingId)?.ref}</td><td>{d.outcome?.replace(/_/g, ' ')}</td><td>{d.resolutionNote}</td></tr>)}</tbody>
          </table>
        </Card>
      )}
    </>
  );
}

export function Reviews() {
  const { reviews, providers } = useAdminState();
  const { run, confirm } = useFeedback();
  const [onlyReported, setOnlyReported] = useState(true);
  const rows = reviews.filter((r) => !onlyReported || r.reported);
  const hide = async (id: string) => {
    const reason = await confirm({ title: 'Hide this review?', body: 'It stops showing on the provider profile. The author is told the reason.', confirmLabel: 'Hide review', danger: true, needReason: true });
    if (reason !== null) run(() => api.setReviewHidden(id, true, reason), 'Review hidden');
  };
  return (
    <>
      <PageHeader title="Review moderation" sub="Only tourists with a completed booking can review. Hide a review only for a rule break (abuse, personal data, off-topic) — never for being negative." />
      <div className="row filters">
        <button className={`chip ${onlyReported ? 'chip-on' : ''}`} onClick={() => setOnlyReported(true)}>Reported ({reviews.filter((r) => r.reported).length})</button>
        <button className={`chip ${!onlyReported ? 'chip-on' : ''}`} onClick={() => setOnlyReported(false)}>All ({reviews.length})</button>
      </div>
      <Card>
        {rows.length === 0 ? <Empty text="Nothing reported." /> : (
          <table>
            <thead><tr><th>Rating</th><th>Review</th><th>Provider</th><th>Date</th><th>Status</th><th /></tr></thead>
            <tbody>{rows.map((r) => (
              <tr key={r.id}>
                <td className="nowrap"><span className="stars" aria-label={`${r.rating} of 5`}>{'★'.repeat(r.rating)}<span className="muted">{'★'.repeat(5 - r.rating)}</span></span></td>
                <td>{r.text} {r.isDemo && <DemoTag />}{r.reported && <span className="pill pill-warn gap-l">reported</span>}{r.hiddenReason && <div className="muted small">Hidden: {r.hiddenReason}</div>}</td>
                <td><a href={`#provider-${r.providerId}`}>{providers.find((p) => p.id === r.providerId)?.displayName}</a></td>
                <td className="nowrap">{fmtDate(r.createdAt)}</td>
                <td><StatusPill status={r.status} /></td>
                <td className="right">
                  {r.status === 'visible'
                    ? <button className="btn btn-danger btn-sm" onClick={() => hide(r.id)}>Hide</button>
                    : <button className="btn btn-secondary btn-sm" onClick={() => run(() => api.setReviewHidden(r.id, false), 'Review restored')}>Restore</button>}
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
  const { feedback } = useAdminState();
  const { run } = useFeedback();
  return (
    <>
      <PageHeader title="App feedback" sub="Suggestions and problems sent from the tourist, guide and partner apps." />
      <Card>
        {feedback.length === 0 ? <Empty text="No feedback yet." /> : (
          <table>
            <thead><tr><th>From</th><th>Area</th><th>Message</th><th>Date</th><th>Status</th><th /></tr></thead>
            <tbody>{feedback.map((f) => (
              <tr key={f.id}>
                <td>{f.from} {f.isDemo && <DemoTag />}</td><td>{f.area}</td><td>{f.text}</td><td className="nowrap">{fmtDate(f.createdAt)}</td><td><StatusPill status={f.status} /></td>
                <td className="right">{f.status === 'new'
                  ? <button className="btn btn-secondary btn-sm" onClick={() => run(() => api.setFeedbackDone(f.id, true), 'Marked as done')}><Icon name="check" size={14} /> Done</button>
                  : <button className="btn btn-ghost btn-sm" onClick={() => run(() => api.setFeedbackDone(f.id, false), 'Reopened')}>Reopen</button>}</td>
              </tr>
            ))}</tbody>
          </table>
        )}
      </Card>
    </>
  );
}

export function Places() {
  const { places } = useAdminState();
  const { run } = useFeedback();
  const [town, setTown] = useState('all');
  const towns = ['all', ...Array.from(new Set(places.map((p) => p.town)))];
  const rows = places.filter((p) => town === 'all' || p.town === town);
  return (
    <>
      <PageHeader title="Places & sources" sub="The real restaurant catalogue used by the app (22 records). Every record lists its sources and the date they were last checked. Re-check every 3 months." />
      <div className="row filters">{towns.map((t) => <button key={t} className={`chip ${town === t ? 'chip-on' : ''}`} onClick={() => setTown(t)}>{t}</button>)}</div>
      <Card>
        <table>
          <thead><tr><th>Place</th><th>Town</th><th>Sources</th><th>Checked</th><th /></tr></thead>
          <tbody>{rows.map((p) => (
            <tr key={p.id}>
              <td><strong>{p.name}</strong>{p.needsRecheck && <span className="pill pill-warn gap-l">re-check</span>}</td>
              <td>{p.town}</td>
              <td>{p.sources.map((s, i) => <a key={i} className="src" href={s.url} target="_blank" rel="noreferrer">{s.title}</a>)}</td>
              <td className="nowrap">{fmtDate(p.checkedOn)}</td>
              <td className="right nowrap">
                {p.checkedOn !== todayIso() && <button className="btn btn-secondary btn-sm" onClick={() => run(() => api.markPlaceChecked(p.id), 'Marked as checked today')}>Mark checked</button>}
                {!p.needsRecheck && <button className="btn btn-ghost btn-sm" onClick={() => run(() => api.flagPlaceRecheck(p.id), 'Flagged for re-check')}>Flag</button>}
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
      <PageHeader title="Trip planner · evaluation" sub="The Plan tab uses a rule-based planning engine. No AI language model is connected yet, so no AI-generated plans or costs exist to review." />
      <div className="tiles">
        <div className="tile"><span className="tile-n">{EVAL.engineHardPassed}/{EVAL.engineCases}</span><span className="tile-l">Engine cases passing every hard rule</span></div>
        <div className="tile"><span className="tile-n">{EVAL.softPassed}/{EVAL.softTotal}</span><span className="tile-l">Soft expectations met</span></div>
        <div className="tile"><span className="tile-n">{EVAL.parserCases}</span><span className="tile-l">Cases waiting for the LLM layer</span></div>
        <div className="tile"><span className="tile-n">0</span><span className="tile-l">AI cost so far (no model connected)</span></div>
      </div>
      <Card title="What the hard rules check">
        <ul className="plain">
          <li>No overlapping times; correct number of days and dates</li>
          <li>Daily driving within the traveller’s limit</li>
          <li>Only real catalogue places, restaurants and approved listings</li>
          <li>No invented meal prices; every cost says where it came from</li>
          <li>Allergies, age limits and seats respected; budget kept or the overage disclosed</li>
          <li>Commission never changes ranking</li>
        </ul>
        <p className="muted small">Recorded from <code>flutter test</code> on {fmtDate(EVAL.ranOn)}. Source cases: <code>data/eval/planner_eval_cases.json</code>.</p>
      </Card>
    </>
  );
}

export function Settings() {
  const { rules, cancellation } = useAdminState();
  const { run, confirm } = useFeedback();
  const [vals, setVals] = useState<Record<string, string>>({});
  const keyOf = (scope: string, key?: string) => `${scope}:${key ?? ''}`;
  const save = async (scope: 'default' | 'category' | 'provider', key: string | undefined, current: number) => {
    const pct = Number(vals[keyOf(scope, key)]);
    const ok = await confirm({ title: 'Change commission rate?', body: `From ${current / 100}% to ${pct}%. Applies to new bookings only; providers must be told before it takes effect.`, confirmLabel: 'Change rate' });
    if (ok !== null && run(() => api.setCommissionRate(scope, key, Math.round(pct * 100)), 'Commission rate updated')) setVals((v) => ({ ...v, [keyOf(scope, key)]: '' }));
  };
  return (
    <>
      <PageHeader title="Policy settings" sub="Rates and rules the platform applies. Placeholder values until agreed with providers." />
      <div className="cols">
        <Card title="Commission rates" className="grow">
          <table>
            <thead><tr><th>Applies to</th><th className="right">Rate</th><th>New rate (%)</th><th /></tr></thead>
            <tbody>{rules.map((r) => {
              const k = keyOf(r.scope, r.key);
              return (
                <tr key={k}>
                  <td>{r.scope === 'default' ? 'Default' : `${r.scope}: ${r.key}`}</td>
                  <td className="right">{r.rateBps / 100}%</td>
                  <td><input type="number" min={0} max={30} step={0.5} value={vals[k] ?? ''} onChange={(e) => setVals((v) => ({ ...v, [k]: e.target.value }))} placeholder={`${r.rateBps / 100}`} /></td>
                  <td className="right"><button className="btn btn-primary btn-sm" disabled={!vals[k]} onClick={() => save(r.scope, r.key, r.rateBps)}>Save</button></td>
                </tr>
              );
            })}</tbody>
          </table>
          <p className="muted small">Tourists never pay a hidden fee; commission comes out of the provider’s price on completed bookings.</p>
        </Card>
        <Card title="Cancellation policy (shown before booking)" className="side">
          <table><tbody>{cancellation.map((c) => <tr key={c.label}><td>{c.label}</td><td className="right">{c.refundPercent}% refund</td></tr>)}</tbody></table>
          <p className="muted small">Editing this needs a backend rule so existing bookings keep the policy they were booked under.</p>
        </Card>
      </div>
    </>
  );
}
