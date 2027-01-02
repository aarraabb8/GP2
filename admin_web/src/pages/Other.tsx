import { useState } from 'react';
import { api, can, commissionFor, expiringSoon, hasExpiredDocument, useAdminState, useCan } from '../data/api';
import type { BookingStatus, Notice, Permission, Role } from '../data/types';
import { ROLE_PERMISSIONS } from '../data/types';
import {
  adminName, BarChart, Card, DemoTag, docLabel, Empty, ExportButton, fmtDate, Icon, PageHeader, providerTypeLabel,
  RoleNote, statusLabel, StatusPill, Timeline, useFeedback, type TimelineItem,
} from '../components/ui';
import { t } from '../i18n';

/* ───────────── Overview ───────────── */

export function Overview() {
  const s = useAdminState();
  const { run } = useFeedback();
  const canNotify = can(s.currentAdmin.role, 'notify');
  const expiring = s.providers.map((p) => ({ p, on: expiringSoon(p, 30) })).filter((x) => x.on);
  const reminded = (id: string) => s.notices.some((n) => n.related === `provider/${id}` && n.subject === 'Your licence expires soon');
  const tiles: [string, number, string, string, boolean][] = [
    ['Applications waiting', s.providers.filter((p) => p.status === 'pending').length, '#verification', 'shield', true],
    ['Trips waiting for approval', s.listings.filter((l) => l.status === 'draft').length, '#listings', 'ticket', true],
    ['Open disputes', s.disputes.filter((d) => d.status === 'open').length, '#disputes', 'scale', true],
    ['Reported reviews', s.reviews.filter((r) => r.reported).length, '#reviews', 'star', true],
    ['Licences expiring (30 days)', expiring.length, '#overview-expiring', 'key', true],
    ['Booking requests', s.bookings.filter((b) => b.status === 'requested').length, '#bookings', 'ticket', false],
    ['Approved providers', s.providers.filter((p) => p.status === 'approved').length, '#providers', 'users', false],
    ['New feedback', s.feedback.filter((f) => f.status === 'new').length, '#feedback', 'chat', false],
    ['Messages waiting to send', s.notices.length, '#notifications', 'bell', false],
  ];
  const byStatus: BookingStatus[] = ['requested', 'confirmed', 'completed', 'cancelled_by_tourist', 'cancelled_by_provider', 'declined'];
  const listing = (id: string) => s.listings.find((l) => l.id === id);
  const commissionByProvider = s.providers
    .map((p) => ({ label: p.displayName, href: `#provider-${p.id}`, value: Math.round(s.bookings.filter((b) => b.providerId === p.id).reduce((sum, b) => sum + (commissionFor(b, listing(b.listingId), s.rules)?.amountJod ?? 0), 0) * 100) / 100 }))
    .filter((r) => r.value > 0)
    .sort((a, b) => b.value - a.value);
  return (
    <>
      <PageHeader title={t('Overview')} sub={t('What needs attention today. Counts come from the current data source; no revenue is shown until a payment provider is connected.')} />
      <div className="tiles">
        {tiles.map(([label, n, href, icon, hot]) => (
          <a className={`tile ${n > 0 && hot ? 'tile-hot' : ''}`} key={label} href={href === '#overview-expiring' ? '#overview' : href}
            onClick={href === '#overview-expiring' ? (e) => { e.preventDefault(); document.getElementById('expiring')?.scrollIntoView({ behavior: 'smooth' }); } : undefined}>
            <span className="tile-top"><Icon name={icon} size={18} /><span className="tile-n">{n}</span></span>
            <span className="tile-l">{t(label)}</span>
          </a>
        ))}
      </div>
      <div className="cols">
        <Card title={t('Bookings by status')} className="grow" right={s.mode === 'demo' ? <DemoTag /> : undefined}>
          <BarChart rows={byStatus.map((st) => ({ label: statusLabel(st), value: s.bookings.filter((b) => b.status === st).length, href: '#bookings' }))} />
          <p className="muted small">{s.mode === 'demo' ? t('Count of bookings in the current data. Sample data only — not a real trend.') : t('Count of bookings on the server.')}</p>
        </Card>
        <Card title={t('Commission owed by provider (JOD, not collected)')} className="side" right={s.mode === 'demo' ? <DemoTag /> : undefined}>
          {s.rules.length === 0 ? <Empty text={t('No commission rate is stored on the server yet.')} /> : commissionByProvider.length === 0 ? <Empty text={t('No confirmed or completed bookings yet.')} /> : <BarChart rows={commissionByProvider} unit="JOD " />}
          <p className="muted small">{t('Confirmed and completed bookings under the current rates.')}</p>
        </Card>
      </div>
      <div id="expiring">
        <Card title={t('Licences expiring within 30 days')}>
          {expiring.length === 0 ? <Empty text={t('No licences expire in the next 30 days.')} /> : (
            <table>
              <thead><tr><th>{t('Provider')}</th><th>{t('Expires')}</th><th /></tr></thead>
              <tbody>{expiring.map(({ p, on }) => (
                <tr key={p.id}>
                  <td><a href={`#provider-${p.id}`}>{p.displayName}</a> {p.isDemo && <DemoTag />}</td>
                  <td className="nowrap bad">{fmtDate(on)}</td>
                  <td className="right">{reminded(p.id)
                    ? <span className="pill pill-ok">{t('Reminder queued')}</span>
                    : <button className="btn btn-secondary btn-sm" disabled={!canNotify} onClick={() => run(() => api.sendExpiryReminder(p.id), t('Reminder queued'))}><Icon name="bell" size={14} /> {t('Send reminder')}</button>}</td>
                </tr>
              ))}</tbody>
            </table>
          )}
        </Card>
      </div>
      <Card title={t('Recent activity')} right={<a className="link" href="#audit">{t('Full audit log')} →</a>}>
        <Timeline empty={t('No admin actions yet.')} items={s.audit.slice(0, 6).map((a) => ({ at: a.at, title: <><code>{a.action}</code> · {a.target}</>, detail: `${adminName(a.actor, s.admins, s.actorNames)}${a.details ? ` — ${a.details}` : ''}` }))} />
      </Card>
    </>
  );
}

/* ───────────── Providers ───────────── */

export function Providers() {
  const { providers, listings } = useAdminState();
  const [q, setQ] = useState('');
  const [status, setStatus] = useState('all');
  const rows = providers.filter((p) => (status === 'all' || p.status === status) && `${p.displayName} ${p.region}`.toLowerCase().includes(q.toLowerCase()));
  return (
    <>
      <PageHeader title={t('Providers')} sub={t('Guides, hosts and businesses. Open one to see documents, listings and history.')}
        right={<>
          <input type="search" aria-label={t('Search name or region')} placeholder={t('Search name or region')} value={q} onChange={(e) => setQ(e.target.value)} />
          <ExportButton kind="providers" header={['id', 'name', 'category', 'region', 'status', 'approved_on', 'listings', 'next_expiry', 'demo']}
            rows={() => rows.map((p) => [p.id, p.displayName, p.type, p.region, p.status, p.approvedAt ?? '', listings.filter((l) => l.providerId === p.id).length, p.documents.map((d) => d.expiresOn).filter(Boolean).sort()[0] ?? '', p.isDemo])} />
        </>} />
      <div className="row filters">
        {['all', 'approved', 'pending', 'changes_requested', 'rejected', 'suspended'].map((st) => (
          <button key={st} className={`chip ${status === st ? 'chip-on' : ''}`} onClick={() => setStatus(st)}>{statusLabel(st)}</button>
        ))}
      </div>
      <Card>
        {rows.length === 0 ? <Empty text={t('No providers match.')} /> : (
          <table>
            <thead><tr><th>{t('Name')}</th><th>{t('Category')}</th><th>{t('Region')}</th><th>{t('Status')}</th><th>{t('Approved')}</th><th>{t('Listings')}</th><th /></tr></thead>
            <tbody>
              {rows.map((p) => (
                <tr key={p.id} className="clickable" onClick={() => (location.hash = `provider-${p.id}`)}>
                  <td><strong>{p.displayName}</strong> {p.isDemo && <DemoTag />}{expiringSoon(p) && <span className="pill pill-warn gap-l">{t('licence expiring')}</span>}</td>
                  <td>{providerTypeLabel(p.type)}</td>
                  <td>{p.region}</td>
                  <td><StatusPill status={p.status} /></td>
                  <td className="nowrap">{p.approvedAt ? fmtDate(p.approvedAt) : '—'}</td>
                  <td>{listings.filter((l) => l.providerId === p.id).length}</td>
                  <td className="right"><Icon name="chevron" size={16} /></td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </Card>
    </>
  );
}

/** Writes a message into the outbox. Nothing is sent until a messaging service exists. */
export function MessageForm({ to }: { to: Pick<Notice, 'toKind' | 'toLabel' | 'related'> }) {
  const allowed = useCan('notify');
  const { mode } = useAdminState();
  const live = mode === 'live';
  const { run } = useFeedback();
  const [subject, setSubject] = useState('');
  const [body, setBody] = useState('');
  if (!allowed) return <p className="muted small"><Icon name="lock" size={14} /> {t('Your role cannot send messages.')}</p>;
  return (
    <div className="stack">
      <input aria-label={t('Subject')} placeholder={t('Subject')} maxLength={live ? 120 : undefined} value={subject} onChange={(e) => setSubject(e.target.value)} />
      <textarea aria-label={t('Message')} placeholder={t('Message to {name}', { name: to.toLabel })} maxLength={live ? 2000 : undefined} value={body} onChange={(e) => setBody(e.target.value)} />
      <div className="row end">
        <button className="btn btn-primary btn-sm" disabled={!subject.trim() || !body.trim()}
          onClick={() => run(() => api.sendMessage(to, subject, body), live ? t('Message sent — it shows in their notifications in the app') : t('Message queued — see Notifications')) && (setSubject(''), setBody(''))}>
          <Icon name="bell" size={14} /> {live ? t('Send message') : t('Queue message')}
        </button>
      </div>
    </div>
  );
}

export function ProviderDetail({ id }: { id: string }) {
  const s = useAdminState();
  const { run, confirm } = useFeedback();
  const canSuspend = can(s.currentAdmin.role, 'suspend_providers');
  const p = s.providers.find((x) => x.id === id);
  if (!p) return <Empty text={t('Provider not found.')} />;
  const lst = s.listings.filter((l) => l.providerId === id);
  const bks = s.bookings.filter((b) => b.providerId === id);
  const history = s.audit.filter((a) => a.target.startsWith(`provider/${id}`));
  const exp = expiringSoon(p, 60);
  const suspend = async () => {
    const reason = await confirm({ title: t('Suspend {name}?', { name: p.displayName }), body: t('They disappear from the tourist app and their published listings are suspended. Existing bookings are not cancelled automatically.'), confirmLabel: t('Suspend'), danger: true, needReason: true });
    if (reason !== null) run(() => api.suspendProvider(p.id, reason), t('Provider suspended'));
  };
  return (
    <>
      <PageHeader back={{ href: '#providers', label: t('Providers') }} title={p.displayName} sub={`${providerTypeLabel(p.type)} · ${p.region} · ${p.languages.join(', ')} · ${p.specialties.join(', ')}`}
        right={<>
          <StatusPill status={p.status} />{p.isDemo && <DemoTag />}
          {p.status === 'approved' && <button className="btn btn-danger" disabled={!canSuspend} title={canSuspend ? undefined : t('Your role cannot do this')} onClick={suspend}>{t('Suspend')}</button>}
          {p.status === 'suspended' && <button className="btn btn-secondary" disabled={!canSuspend} onClick={() => run(() => api.restoreProvider(p.id), t('Provider restored'))}>{t('Restore')}</button>}
          {p.status === 'pending' && <a className="btn btn-primary" href={`#review-${p.id}`}>{t('Review application')}</a>}
        </>} />
      {exp && (
        <div className="alert alert-warn row">
          <span>{t('A document expires on {date}.', { date: fmtDate(exp) })}</span>
          <button className="btn btn-secondary btn-sm" disabled={!can(s.currentAdmin.role, 'notify')} onClick={() => run(() => api.sendExpiryReminder(p.id), t('Reminder queued'))}><Icon name="bell" size={14} /> {t('Send reminder')}</button>
        </div>
      )}
      <div className="cols">
        <Card title={t('Documents')} className="grow">
          <table>
            <thead><tr><th>{t('Document')}</th><th>{t('Number')}</th><th>{t('Expires')}</th><th /></tr></thead>
            <tbody>{p.documents.map((d) => (
              <tr key={d.storageRef || d.kind}><td>{docLabel(d.kind)}</td><td>{d.number ?? '—'}</td><td className={d.expiresOn && hasExpiredDocument({ ...p, documents: [d] }) ? 'bad' : ''}>{fmtDate(d.expiresOn)}</td>
                <td className="right"><button className="btn btn-ghost btn-sm" disabled={!can(s.currentAdmin.role, 'verify')} onClick={() => run(() => api.viewDocument(p.id, s.mode === 'live' ? d.storageRef : d.kind), s.mode === 'live' ? t('Document opened in a new tab') : t('Document view logged'))} hidden={s.mode === 'live' && !d.storageRef}>{t('View')}</button></td></tr>
            ))}</tbody>
          </table>
        </Card>
        <Card title={t('Badge shown to tourists')} className="side">
          {p.status === 'approved'
            ? s.mode === 'live'
              ? <p className="muted">{t('The server stores no approval date. The app shows “Licence not verified” until the licence itself is marked verified in the database; there is no button for that yet.')}</p>
              : <p><strong>{providerTypeLabel(p.type)}</strong> · {t('checked by JordanSide on {date}', { date: fmtDate(p.approvedAt) })}</p>
            : <p className="muted">{t('Not visible to tourists')} ({statusLabel(p.status)}).</p>}
          {p.lastDecisionReason && <p className="small muted">{t('Last reason')}: “{p.lastDecisionReason}”</p>}
        </Card>
      </div>
      <div className="cols">
        <Card title={`${t('Listings')} (${lst.length})`} className="grow">
          {lst.length === 0 ? <Empty text={t('No listings yet.')} /> : (
            <ul className="plain">{lst.map((l) => <li key={l.id}><a href="#listings">{l.title}</a> <StatusPill status={l.status} /></li>)}</ul>
          )}
          <h3>{t('Bookings')} ({bks.length})</h3>
          {bks.length === 0 ? <Empty text={t('No bookings yet.')} /> : (
            <ul className="plain">{bks.map((b) => <li key={b.id}><a href={`#booking-${b.id}`}>{b.ref}</a> · {fmtDate(b.date)} <StatusPill status={b.status} /></li>)}</ul>
          )}
        </Card>
        <Card title={t('Message this provider')} className="side">
          <MessageForm to={{ toKind: 'provider', toLabel: p.displayName, related: `provider/${p.id}` }} />
        </Card>
      </div>
      <Card title={t('History')}>
        <Timeline empty={t('No admin actions yet.')} items={history.map((h) => ({ at: h.at, title: <><code>{h.action}</code> · {adminName(h.actor, s.admins, s.actorNames)}</>, detail: h.details }))} />
      </Card>
    </>
  );
}

/* ───────────── Listings ───────────── */

export function Listings() {
  const { listings, providers } = useAdminState();
  const allowed = useCan('moderate_listings');
  const { run, confirm } = useFeedback();
  const name = (id: string) => providers.find((p) => p.id === id)?.displayName ?? id;
  const reject = async (id: string, title: string) => {
    const reason = await confirm({ title: t('Reject “{title}”?', { title }), body: t('Tourists will not see it. The reason is saved on the trip.'), confirmLabel: t('Reject'), danger: true, needReason: true });
    if (reason !== null) run(() => api.reviewListing(id, false, reason), t('Trip rejected'));
  };
  const suspend = async (id: string, title: string) => {
    const reason = await confirm({ title: t('Suspend “{title}”?', { title }), body: t('Tourists can no longer see or book it. The provider is told the reason.'), confirmLabel: t('Suspend listing'), danger: true, needReason: true });
    if (reason !== null) run(() => api.setListingSuspended(id, true, reason), t('Listing suspended'));
  };
  return (
    <>
      <PageHeader title={t('Listings')} sub={t('Trips and experiences published by approved providers.')}
        right={<ExportButton kind="listings" header={['id', 'title', 'type', 'provider', 'region', 'price_per_person_jod', 'min_group', 'max_group', 'status', 'demo']}
          rows={() => listings.map((l) => [l.id, l.title, l.type, name(l.providerId), l.region, l.pricePerPersonJod, l.minGroup, l.maxGroup, l.status, l.isDemo])} />} />
      <RoleNote allowed={allowed} />
      <Card>
        <table>
          <thead><tr><th>{t('Title')}</th><th>{t('Type')}</th><th>{t('Provider')}</th><th>{t('Region')}</th><th className="right">{t('Price / person')}</th><th>{t('Group')}</th><th>{t('Status')}</th><th /></tr></thead>
          <tbody>
            {[...listings].sort((a, b) => Number(b.status === 'draft') - Number(a.status === 'draft')).map((l) => (
              <tr key={l.id}>
                <td><strong>{l.title}</strong> {l.isDemo && <DemoTag />}{l.startsAt && <div className="muted small">{fmtDate(l.startsAt.slice(0, 10))}</div>}{l.suspendedReason && <div className="muted small">{l.suspendedReason}</div>}{l.reviewNote && <div className="muted small">{t(l.reviewNote)}</div>}</td>
                <td>{t(l.type.replace('_', ' '))}</td>
                <td><a href={`#provider-${l.providerId}`}>{name(l.providerId)}</a></td>
                <td>{l.region}</td>
                <td className="right nowrap">JOD {l.pricePerPersonJod}</td>
                <td className="nowrap">{l.minGroup}–{l.maxGroup}</td>
                <td>{l.hiddenByGuide ? <span className="pill pill-muted">{t('Hidden by the guide')}</span> : l.rejected ? <StatusPill status="rejected" /> : <StatusPill status={l.status} />}</td>
                <td className="right">
                  {l.status === 'draft' && <>
                    <button className="btn btn-primary btn-sm" disabled={!allowed} onClick={() => run(() => api.reviewListing(l.id, true), t('Trip approved — tourists can see it'))}>{t('Approve')}</button>{' '}
                    <button className="btn btn-danger btn-sm" disabled={!allowed} onClick={() => reject(l.id, l.title)}>{t('Reject')}</button>
                  </>}
                  {l.status === 'published' && <button className="btn btn-danger btn-sm" disabled={!allowed} onClick={() => suspend(l.id, l.title)}>{t('Suspend')}</button>}
                  {l.status === 'suspended' && !l.hiddenByGuide && <button className="btn btn-secondary btn-sm" disabled={!allowed} onClick={() => run(() => api.setListingSuspended(l.id, false), t('Listing restored'))}>{t('Restore')}</button>}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </Card>
    </>
  );
}

/* ───────────── Bookings ───────────── */

const STATUSES: (BookingStatus | 'all')[] = ['all', 'requested', 'confirmed', 'completed', 'cancelled_by_tourist', 'cancelled_by_provider', 'declined'];

export function Bookings() {
  const { bookings, listings, providers, rules } = useAdminState();
  const [filter, setFilter] = useState<BookingStatus | 'all'>('all');
  const rows = bookings.filter((b) => filter === 'all' || b.status === filter);
  const listing = (id: string) => listings.find((l) => l.id === id);
  const pname = (id: string) => providers.find((p) => p.id === id)?.displayName ?? id;
  const owed = rows.reduce((sum, b) => sum + (commissionFor(b, listing(b.listingId), rules)?.amountJod ?? 0), 0);
  return (
    <>
      <PageHeader title={t('Bookings')} sub={t('Payments are not connected: bookings are “request to book · pay the organizer on the day”. Commission shows what would be owed under the agreed rate.')}
        right={<ExportButton kind="bookings" header={['ref', 'listing', 'provider', 'tourist', 'date', 'seats', 'gross_jod', 'commission_rate_pct', 'commission_jod', 'status', 'policy_version', 'dispute_open', 'demo']}
          rows={() => rows.map((b) => { const c = commissionFor(b, listing(b.listingId), rules); return [b.ref, listing(b.listingId)?.title ?? b.listingId, pname(b.providerId), b.touristLabel, b.date, b.seats, b.grossJod, c ? c.rateBps / 100 : '', c ? c.amountJod.toFixed(2) : '', b.status, b.policyVersion, b.disputeOpen, b.isDemo]; })} />} />
      <div className="row filters">
        {STATUSES.map((st) => <button key={st} className={`chip ${filter === st ? 'chip-on' : ''}`} onClick={() => setFilter(st)}>{statusLabel(st)}</button>)}
      </div>
      <Card right={<span className="muted small">{t('Commission owed on shown rows')}: <strong>JOD {owed.toFixed(2)}</strong> ({t('not collected')})</span>}>
        {rows.length === 0 ? <Empty text={t('No bookings with this status.')} /> : (
          <table>
            <thead><tr><th>{t('Ref')}</th><th>{t('Listing')}</th><th>{t('Provider')}</th><th>{t('Date')}</th><th className="right">{t('Seats')}</th><th className="right">{t('Gross')}</th><th className="right">{t('Commission')}</th><th>{t('Status')}</th><th /></tr></thead>
            <tbody>
              {rows.map((b) => {
                const l = listing(b.listingId);
                const c = commissionFor(b, l, rules);
                return (
                  <tr key={b.id} className="clickable" onClick={() => (location.hash = `booking-${b.id}`)}>
                    <td className="nowrap"><a href={`#booking-${b.id}`} onClick={(e) => e.stopPropagation()}><strong>{b.ref}</strong></a> {b.isDemo && <DemoTag />}</td>
                    <td>{l?.title ?? b.title ?? b.listingId}</td>
                    <td>{pname(b.providerId)}</td>
                    <td className="nowrap">{fmtDate(b.date)}</td>
                    <td className="right">{b.seats}</td>
                    <td className="right nowrap">JOD {b.grossJod}</td>
                    <td className="right nowrap">{c ? `JOD ${c.amountJod.toFixed(2)} · ${c.rateBps / 100}%` : '—'}</td>
                    <td className="nowrap"><StatusPill status={b.status} />{b.disputeOpen && <span className="pill pill-bad gap-l">{t('dispute')}</span>}{b.attendance && <span className={`pill ${b.attendance === 'present' ? 'pill-ok' : 'pill-warn'} gap-l`}>{t(b.attendance === 'present' ? 'Attended' : 'Did not come')}</span>}</td>
                    <td className="right"><Icon name="chevron" size={16} /></td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        )}
      </Card>
    </>
  );
}

const EVENT_TITLE: Record<string, string> = {
  requested: 'Booking requested', confirmed: 'Confirmed', declined: 'Declined', cancelled: 'Cancelled', completed: 'Trip completed', note: 'Admin note', checked_in: 'Checked in at the trip', no_show: 'Did not come',
};
const EVENT_TONE: Record<string, TimelineItem['tone']> = { requested: 'warn', confirmed: 'ok', completed: 'ok', declined: 'bad', cancelled: 'bad', note: 'muted', checked_in: 'ok', no_show: 'bad' };

export function BookingDetail({ id }: { id: string }) {
  const s = useAdminState();
  const { run } = useFeedback();
  const canNote = can(s.currentAdmin.role, 'booking_notes');
  const [note, setNote] = useState('');
  const b = s.bookings.find((x) => x.id === id);
  if (!b) return <Empty text={t('Booking not found.')} />;
  const l = s.listings.find((x) => x.id === b.listingId);
  const p = s.providers.find((x) => x.id === b.providerId);
  const c = commissionFor(b, l, s.rules);
  const policy = s.policies.find((v) => v.version === b.policyVersion);
  const latest = s.policies[s.policies.length - 1];
  const dispute = s.disputes.filter((d) => d.bookingId === id);
  const items: TimelineItem[] = [
    ...b.events.map((e) => ({ at: e.at, title: `${t(EVENT_TITLE[e.kind])} · ${t(e.by)}`, detail: e.note, tone: EVENT_TONE[e.kind] })),
    ...dispute.flatMap((d) => [
      { at: `${d.openedAt}T00:00:00`, title: `${t('Dispute opened')} · ${t(d.openedBy)}`, detail: d.summary, tone: 'bad' as const },
      ...(d.status === 'resolved' && d.resolvedAt ? [{ at: d.resolvedAt, title: `${t('Dispute resolved')} · ${statusLabel(d.outcome ?? '')}`, detail: d.resolutionNote, tone: 'ok' as const }] : []),
    ]),
    ...s.reviews.filter((r) => r.bookingId === id).map((r) => ({ at: `${r.createdAt}T00:00:00`, title: `${t('Review posted')} · ${'★'.repeat(r.rating)}`, detail: r.text, tone: 'muted' as const })),
    ...s.notices.filter((n) => n.related === `booking/${id}`).map((n) => ({ at: n.at, title: `${t('Message queued')} → ${n.toLabel}`, detail: n.subject, tone: 'muted' as const })),
  ].sort((x, y) => x.at.localeCompare(y.at));
  return (
    <>
      <PageHeader back={{ href: '#bookings', label: t('Bookings') }} title={`${t('Booking')} ${b.ref}`} sub={`${l?.title ?? b.listingId} · ${fmtDate(b.date)}`}
        right={<><StatusPill status={b.status} />{b.disputeOpen && <a className="pill pill-bad" href="#disputes">{t('dispute open')}</a>}{b.isDemo && <DemoTag />}</>} />
      <div className="cols">
        <Card title={t('Summary')} className="grow">
          <dl className="facts">
            <dt>{t('Listing')}</dt><dd>{l?.title ?? b.listingId}</dd>
            <dt>{t('Provider')}</dt><dd>{p ? <a href={`#provider-${p.id}`}>{p.displayName}</a> : b.providerId}</dd>
            <dt>{t('Tourist')}</dt><dd>{b.touristLabel}</dd>
            <dt>{t('Trip date')}</dt><dd>{fmtDate(b.date)}</dd>
            <dt>{t('Seats')}</dt><dd>{b.seats}</dd>
            {b.attendance && <><dt>{t('Attendance')}</dt><dd>{t(b.attendance === 'present' ? 'Attended' : 'Did not come')}</dd></>}
            <dt>{t('Gross')}</dt><dd>JOD {b.grossJod} <span className="muted small">({t('paid to the organizer on the day')})</span></dd>
            <dt>{t('Commission')}</dt><dd>{c ? `JOD ${c.amountJod.toFixed(2)} · ${c.rateBps / 100}% (${t('not collected')})` : s.rules.length === 0 ? t('No commission rate is stored on the server yet.') : t('None — booking not confirmed')}</dd>
          </dl>
        </Card>
        <Card title={t('Cancellation policy v{n}', { n: b.policyVersion })} className="side">
          <p className="muted small">{t('The version the tourist agreed to when booking. Later changes do not apply to this booking.')}</p>
          {policy && <table><tbody>{policy.tiers.map((tier) => <tr key={tier.label}><td>{t(tier.label)}</td><td className="right nowrap">{tier.refundPercent}%</td></tr>)}</tbody></table>}
          {latest.version !== b.policyVersion && <p className="small alert">{t('Current policy is v{n}; this booking keeps v{m}.', { n: latest.version, m: b.policyVersion })}</p>}
        </Card>
      </div>
      <Card title={t('Timeline')}>
        <Timeline items={items} empty={t('No events yet.')} />
      </Card>
      <div className="cols">
        <Card title={t('Internal note')} className="grow">
          {canNote ? (
            <>
              <textarea aria-label={t('Internal note')} placeholder={t('Only admins see this. It is added to the timeline and the audit log.')} value={note} onChange={(e) => setNote(e.target.value)} />
              <div className="row end"><button className="btn btn-primary btn-sm" disabled={!note.trim()} onClick={() => run(() => api.addBookingNote(b.id, note), t('Note added')) && setNote('')}>{t('Add note')}</button></div>
            </>
          ) : <p className="muted small"><Icon name="lock" size={14} /> {t('Your role cannot add booking notes.')}</p>}
        </Card>
        <Card title={t('Message the tourist')} className="side">
          <MessageForm to={{ toKind: 'tourist', toLabel: b.touristLabel, related: `booking/${b.id}` }} />
        </Card>
      </div>
    </>
  );
}

/* ───────────── Audit log ───────────── */

export function AuditLog() {
  const { audit, admins, actorNames, mode } = useAdminState();
  const [q, setQ] = useState('');
  const rows = audit.filter((a) => `${a.action} ${a.target} ${a.actor} ${a.details}`.toLowerCase().includes(q.toLowerCase()));
  return (
    <>
      <PageHeader title={t('Audit log')} sub={mode === 'live' ? t('Written by the server for every change to its tables (latest 200). Trips, app bookings and feedback are not logged yet.') : t('Append-only: who did what, when, to which record. It cannot be edited from here.')}
        right={<>
          <input type="search" aria-label={t('Search actions, targets, admins')} placeholder={t('Search actions, targets, admins')} value={q} onChange={(e) => setQ(e.target.value)} />
          <ExportButton kind="audit" header={['time', 'admin_id', 'admin', 'action', 'target', 'details']} rows={() => rows.map((a) => [a.at, a.actor, adminName(a.actor, admins, actorNames), a.action, a.target, a.details])} />
        </>} />
      <Card>
        {rows.length === 0 ? <Empty text={t('No entries match.')} /> : (
          <table>
            <thead><tr><th>{t('Time')}</th><th>{t('Admin')}</th><th>{t('Action')}</th><th>{t('Target')}</th><th>{t('Details')}</th></tr></thead>
            <tbody>{rows.map((a) => <tr key={a.id}><td className="nowrap">{a.at.replace('T', ' ')}</td><td className="nowrap">{adminName(a.actor, admins, actorNames)}</td><td><code>{a.action}</code></td><td>{a.target}</td><td>{a.details}</td></tr>)}</tbody>
          </table>
        )}
      </Card>
    </>
  );
}

/* ───────────── Admins & roles ───────────── */

const PERM_LABEL: Record<Permission, string> = {
  verify: 'Verify applications', suspend_providers: 'Suspend providers', moderate_listings: 'Suspend listings', moderate_reviews: 'Hide reviews',
  resolve_disputes: 'Resolve disputes', booking_notes: 'Booking notes', feedback: 'Handle feedback', places: 'Check place sources',
  policy: 'Change commission & policy', notify: 'Queue messages', export: 'Export CSV',
};
const ROLES: Role[] = ['owner', 'reviewer', 'support'];

export function Admins() {
  const { admins, currentAdmin, mode } = useAdminState();
  return (
    <>
      <PageHeader title={t('Admins & roles')} sub={t('What each role can do. The backend must enforce the same table; the admin only mirrors it.')} />
      <Card title={t('Admins')}>
        <table>
          <thead><tr><th>{t('Name')}</th><th>{t('Role')}</th><th /></tr></thead>
          <tbody>{admins.map((a) => (
            <tr key={a.id}>
              <td>{a.name} {mode === 'demo' && <DemoTag />}{a.id === currentAdmin.id && <span className="pill pill-ok gap-l">{t('you')}</span>}</td>
              <td>{t(a.role)}</td>
              <td className="right">{mode === 'demo' && a.id !== currentAdmin.id && <button className="btn btn-secondary btn-sm" onClick={() => api.switchAdmin(a.id)}>{t('View as this role')}</button>}</td>
            </tr>
          ))}</tbody>
        </table>
        <p className="muted small">{mode === 'demo' ? t('Demo only: switching role here shows which buttons each role gets. A real admin signs in and cannot change their own role.') : t('Admins are accounts with role admin on the server. Every admin can do everything the server allows.')}</p>
      </Card>
      <Card title={t('Permissions')}>
        <table>
          <thead><tr><th>{t('Action')}</th>{ROLES.map((r) => <th key={r} className="center">{t(r)}</th>)}</tr></thead>
          <tbody>{(Object.keys(PERM_LABEL) as Permission[]).map((perm) => (
            <tr key={perm}><td>{t(PERM_LABEL[perm])}</td>{ROLES.map((r) => (
              <td key={r} className="center">{ROLE_PERMISSIONS[r].includes(perm)
                ? <span className="yes" aria-label={t('allowed')}><Icon name="check" size={16} /></span>
                : <span className="no" aria-label={t('not allowed')}>—</span>}</td>
            ))}</tr>
          ))}</tbody>
        </table>
      </Card>
    </>
  );
}
