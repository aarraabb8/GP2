import { useState } from 'react';
import { api, commissionFor, hasExpiredDocument, useAdminState } from '../data/api';
import type { BookingStatus } from '../data/types';
import { Card, DemoTag, docLabel, Empty, fmtDate, Icon, PageHeader, providerTypeLabel, StatusPill, useFeedback } from '../components/ui';

export function Overview() {
  const s = useAdminState();
  const expiring = s.providers.filter((p) => p.status === 'approved' && p.documents.some((d) => d.expiresOn && d.expiresOn < new Date(Date.now() + 30 * 864e5).toISOString().slice(0, 10)));
  const tiles: [string, number, string, string][] = [
    ['Applications waiting', s.providers.filter((p) => p.status === 'pending').length, '#verification', 'shield'],
    ['Open disputes', s.disputes.filter((d) => d.status === 'open').length, '#disputes', 'scale'],
    ['Reported reviews', s.reviews.filter((r) => r.reported).length, '#reviews', 'star'],
    ['Booking requests', s.bookings.filter((b) => b.status === 'requested').length, '#bookings', 'ticket'],
    ['Approved providers', s.providers.filter((p) => p.status === 'approved').length, '#providers', 'users'],
    ['Published listings', s.listings.filter((l) => l.status === 'published').length, '#listings', 'map'],
    ['New feedback', s.feedback.filter((f) => f.status === 'new').length, '#feedback', 'chat'],
    ['Places to re-check', s.places.filter((p) => p.needsRecheck).length, '#places', 'pin'],
  ];
  return (
    <>
      <PageHeader title="Overview" sub="What needs attention today. Counts come from the current data source; no revenue is shown until a payment provider is connected." />
      <div className="tiles">
        {tiles.map(([label, n, href, icon]) => (
          <a className={`tile ${n > 0 && ['Applications waiting', 'Open disputes', 'Reported reviews'].includes(label) ? 'tile-hot' : ''}`} key={label} href={href}>
            <span className="tile-top"><Icon name={icon} size={18} /><span className="tile-n">{n}</span></span>
            <span className="tile-l">{label}</span>
          </a>
        ))}
      </div>
      {expiring.length > 0 && (
        <Card title="Licences expiring within 30 days">
          <ul className="plain">{expiring.map((p) => <li key={p.id}><a href={`#provider-${p.id}`}>{p.displayName}</a></li>)}</ul>
        </Card>
      )}
      <Card title="Recent activity" right={<a className="link" href="#audit">Full audit log →</a>}>
        <ul className="timeline">
          {s.audit.slice(0, 6).map((a) => <li key={a.id}><span className="muted small">{a.at.replace('T', ' ')}</span><span><strong>{a.action}</strong> · {a.target} · {a.actor}</span></li>)}
        </ul>
      </Card>
    </>
  );
}

export function Providers() {
  const { providers, listings } = useAdminState();
  const [q, setQ] = useState('');
  const [status, setStatus] = useState('all');
  const rows = providers.filter((p) => (status === 'all' || p.status === status) && `${p.displayName} ${p.region}`.toLowerCase().includes(q.toLowerCase()));
  return (
    <>
      <PageHeader title="Providers" sub="Guides, hosts and businesses. Open one to see documents, listings and history." right={<input type="search" placeholder="Search name or region" value={q} onChange={(e) => setQ(e.target.value)} />} />
      <div className="row filters">
        {['all', 'approved', 'pending', 'changes_requested', 'rejected', 'suspended'].map((s) => (
          <button key={s} className={`chip ${status === s ? 'chip-on' : ''}`} onClick={() => setStatus(s)}>{s.replace(/_/g, ' ')}</button>
        ))}
      </div>
      <Card>
        {rows.length === 0 ? <Empty text="No providers match." /> : (
          <table>
            <thead><tr><th>Name</th><th>Category</th><th>Region</th><th>Status</th><th>Approved</th><th>Listings</th><th /></tr></thead>
            <tbody>
              {rows.map((p) => (
                <tr key={p.id} className="clickable" onClick={() => (location.hash = `provider-${p.id}`)}>
                  <td><strong>{p.displayName}</strong> {p.isDemo && <DemoTag />}</td>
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

export function ProviderDetail({ id }: { id: string }) {
  const s = useAdminState();
  const { run, confirm } = useFeedback();
  const p = s.providers.find((x) => x.id === id);
  if (!p) return <Empty text="Provider not found." />;
  const lst = s.listings.filter((l) => l.providerId === id);
  const history = s.audit.filter((a) => a.target.startsWith(`provider/${id}`));
  const suspend = async () => {
    const reason = await confirm({ title: `Suspend ${p.displayName}?`, body: 'They disappear from the tourist app and their published listings are suspended. Existing bookings are not cancelled automatically.', confirmLabel: 'Suspend', danger: true, needReason: true });
    if (reason !== null) run(() => api.suspendProvider(p.id, reason), 'Provider suspended');
  };
  return (
    <>
      <PageHeader back={{ href: '#providers', label: 'Providers' }} title={p.displayName} sub={`${providerTypeLabel(p.type)} · ${p.region} · ${p.languages.join(', ')} · ${p.specialties.join(', ')}`}
        right={<>
          <StatusPill status={p.status} />{p.isDemo && <DemoTag />}
          {p.status === 'approved' && <button className="btn btn-danger" onClick={suspend}>Suspend</button>}
          {p.status === 'suspended' && <button className="btn btn-secondary" onClick={() => run(() => api.restoreProvider(p.id), 'Provider restored')}>Restore</button>}
          {p.status === 'pending' && <a className="btn btn-primary" href={`#review-${p.id}`}>Review application</a>}
        </>} />
      <div className="cols">
        <Card title="Documents" className="grow">
          <table>
            <thead><tr><th>Document</th><th>Number</th><th>Expires</th><th /></tr></thead>
            <tbody>{p.documents.map((d) => (
              <tr key={d.kind}><td>{docLabel(d.kind)}</td><td>{d.number ?? '—'}</td><td className={d.expiresOn && hasExpiredDocument({ ...p, documents: [d] }) ? 'bad' : ''}>{fmtDate(d.expiresOn)}</td>
                <td className="right"><button className="btn btn-ghost btn-sm" onClick={() => run(() => api.viewDocument(p.id, d.kind), 'Document view logged')}>View</button></td></tr>
            ))}</tbody>
          </table>
        </Card>
        <Card title="Badge shown to tourists" className="side">
          {p.status === 'approved'
            ? <p><strong>{providerTypeLabel(p.type)}</strong> · checked by JordanSide on {fmtDate(p.approvedAt)}</p>
            : <p className="muted">Not visible to tourists ({p.status.replace(/_/g, ' ')}).</p>}
          {p.lastDecisionReason && <p className="small muted">Last reason: “{p.lastDecisionReason}”</p>}
        </Card>
      </div>
      <Card title={`Listings (${lst.length})`}>
        {lst.length === 0 ? <Empty text="No listings yet." /> : (
          <ul className="plain">{lst.map((l) => <li key={l.id}><a href="#listings">{l.title}</a> <StatusPill status={l.status} /></li>)}</ul>
        )}
      </Card>
      <Card title="History">
        {history.length === 0 ? <Empty text="No admin actions yet." /> : (
          <ul className="timeline">{history.map((h) => <li key={h.id}><span className="muted small">{h.at.replace('T', ' ')}</span><span><strong>{h.action}</strong> by {h.actor}{h.details ? ` — ${h.details}` : ''}</span></li>)}</ul>
        )}
      </Card>
    </>
  );
}

export function Listings() {
  const { listings, providers } = useAdminState();
  const { run, confirm } = useFeedback();
  const name = (id: string) => providers.find((p) => p.id === id)?.displayName ?? id;
  const suspend = async (id: string, title: string) => {
    const reason = await confirm({ title: `Suspend “${title}”?`, body: 'Tourists can no longer see or book it. The provider is told the reason.', confirmLabel: 'Suspend listing', danger: true, needReason: true });
    if (reason !== null) run(() => api.setListingSuspended(id, true, reason), 'Listing suspended');
  };
  return (
    <>
      <PageHeader title="Listings" sub="Trips and experiences published by approved providers." />
      <Card>
        <table>
          <thead><tr><th>Title</th><th>Type</th><th>Provider</th><th>Region</th><th className="right">Price / person</th><th>Group</th><th>Status</th><th /></tr></thead>
          <tbody>
            {listings.map((l) => (
              <tr key={l.id}>
                <td><strong>{l.title}</strong> {l.isDemo && <DemoTag />}{l.suspendedReason && <div className="muted small">{l.suspendedReason}</div>}</td>
                <td>{l.type.replace('_', ' ')}</td>
                <td><a href={`#provider-${l.providerId}`}>{name(l.providerId)}</a></td>
                <td>{l.region}</td>
                <td className="right nowrap">JOD {l.pricePerPersonJod}</td>
                <td>{l.minGroup}–{l.maxGroup}</td>
                <td><StatusPill status={l.status} /></td>
                <td className="right">
                  {l.status === 'published' && <button className="btn btn-danger btn-sm" onClick={() => suspend(l.id, l.title)}>Suspend</button>}
                  {l.status === 'suspended' && <button className="btn btn-secondary btn-sm" onClick={() => run(() => api.setListingSuspended(l.id, false), 'Listing restored')}>Restore</button>}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </Card>
    </>
  );
}

const STATUSES: (BookingStatus | 'all')[] = ['all', 'requested', 'confirmed', 'completed', 'cancelled_by_tourist', 'cancelled_by_provider', 'declined'];

export function Bookings() {
  const { bookings, listings, providers, rules } = useAdminState();
  const [filter, setFilter] = useState<BookingStatus | 'all'>('all');
  const rows = bookings.filter((b) => filter === 'all' || b.status === filter);
  const listing = (id: string) => listings.find((l) => l.id === id);
  const owed = rows.reduce((s, b) => s + (commissionFor(b, listing(b.listingId), rules)?.amountJod ?? 0), 0);
  return (
    <>
      <PageHeader title="Bookings" sub="Payments are not connected: bookings are “request to book · pay the organizer on the day”. Commission shows what would be owed under the agreed rate." />
      <div className="row filters">
        {STATUSES.map((s) => <button key={s} className={`chip ${filter === s ? 'chip-on' : ''}`} onClick={() => setFilter(s)}>{s.replace(/_/g, ' ')}</button>)}
      </div>
      <Card right={<span className="muted small">Commission owed on shown rows: <strong>JOD {owed.toFixed(2)}</strong> (not collected)</span>}>
        {rows.length === 0 ? <Empty text="No bookings with this status." /> : (
          <table>
            <thead><tr><th>Ref</th><th>Listing</th><th>Provider</th><th>Date</th><th className="right">Seats</th><th className="right">Gross</th><th className="right">Rate</th><th className="right">Commission</th><th>Status</th></tr></thead>
            <tbody>
              {rows.map((b) => {
                const l = listing(b.listingId);
                const c = commissionFor(b, l, rules);
                return (
                  <tr key={b.id}>
                    <td className="nowrap"><strong>{b.ref}</strong> {b.isDemo && <DemoTag />}</td>
                    <td>{l?.title ?? b.listingId}</td>
                    <td><a href={`#provider-${b.providerId}`}>{providers.find((p) => p.id === b.providerId)?.displayName}</a></td>
                    <td className="nowrap">{fmtDate(b.date)}</td>
                    <td className="right">{b.seats}</td>
                    <td className="right nowrap">JOD {b.grossJod}</td>
                    <td className="right">{c ? `${c.rateBps / 100}%` : '—'}</td>
                    <td className="right nowrap">{c ? `JOD ${c.amountJod.toFixed(2)}` : '—'}</td>
                    <td><StatusPill status={b.status} />{b.disputeOpen && <a className="pill pill-bad gap-l" href="#disputes">dispute</a>}</td>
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

export function AuditLog() {
  const { audit } = useAdminState();
  const [q, setQ] = useState('');
  const rows = audit.filter((a) => `${a.action} ${a.target} ${a.actor} ${a.details}`.toLowerCase().includes(q.toLowerCase()));
  return (
    <>
      <PageHeader title="Audit log" sub="Append-only: who did what, when, to which record. It cannot be edited from here." right={<input type="search" placeholder="Search actions, targets, admins" value={q} onChange={(e) => setQ(e.target.value)} />} />
      <Card>
        {rows.length === 0 ? <Empty text="No entries match." /> : (
          <table>
            <thead><tr><th>Time</th><th>Admin</th><th>Action</th><th>Target</th><th>Details</th></tr></thead>
            <tbody>{rows.map((a) => <tr key={a.id}><td className="nowrap">{a.at.replace('T', ' ')}</td><td>{a.actor}</td><td><code>{a.action}</code></td><td>{a.target}</td><td>{a.details}</td></tr>)}</tbody>
          </table>
        )}
      </Card>
    </>
  );
}

export function Admins() {
  const { admins, currentAdmin } = useAdminState();
  return (
    <>
      <PageHeader title="Admins & roles" sub="Roles are enforced by the backend. Owner: everything. Reviewer: verification, listings, reviews. Support: disputes and feedback." />
      <Card>
        <table>
          <thead><tr><th>ID</th><th>Name</th><th>Role</th></tr></thead>
          <tbody>{admins.map((a) => <tr key={a.id}><td>{a.id}</td><td>{a.name}{a.id === currentAdmin.id && <span className="pill pill-muted gap-l">you</span>}</td><td>{a.role}</td></tr>)}</tbody>
        </table>
      </Card>
    </>
  );
}
