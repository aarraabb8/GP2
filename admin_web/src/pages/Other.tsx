import { useState } from 'react';
import { api, commissionFor, DecisionError, useAdminState } from '../data/api';
import type { BookingStatus } from '../data/types';
import { Card, DemoTag, Empty, fmtDate, PageHeader, providerTypeLabel, StatusPill } from '../components/ui';

export function Overview({ go }: { go: (page: string) => void }) {
  const s = useAdminState();
  const pending = s.providers.filter((p) => p.status === 'pending').length;
  const approved = s.providers.filter((p) => p.status === 'approved').length;
  const published = s.listings.filter((l) => l.status === 'published').length;
  const requested = s.bookings.filter((b) => b.status === 'requested').length;
  const disputes = s.bookings.filter((b) => b.disputeOpen).length;
  const tiles: [string, number, string][] = [
    ['Applications waiting', pending, 'verification'],
    ['Approved providers', approved, 'providers'],
    ['Published listings', published, 'listings'],
    ['Booking requests', requested, 'bookings'],
    ['Open disputes', disputes, 'bookings'],
  ];
  return (
    <>
      <PageHeader title="Overview" sub="Counts from the current data source. No revenue is shown until a payment provider is connected." />
      <div className="tiles">
        {tiles.map(([label, n, page]) => (
          <button className="tile" key={label} onClick={() => go(page)}>
            <span className="tile-n">{n}</span>
            <span className="muted">{label}</span>
          </button>
        ))}
      </div>
      <Card title="Recent activity">
        <ul className="history">
          {s.audit.slice(0, 6).map((a) => <li key={a.id}><span className="muted">{a.at.replace('T', ' ')}</span> · {a.actor} · {a.action} · {a.target}</li>)}
        </ul>
      </Card>
    </>
  );
}

export function Providers() {
  const { providers, listings } = useAdminState();
  const [reason, setReason] = useState<Record<string, string>>({});
  const [error, setError] = useState<string | null>(null);
  return (
    <>
      <PageHeader title="Providers" sub="Guides, hosts and businesses. Suspending hides them and their listings from tourists." />
      {error && <p className="bad">{error}</p>}
      <Card>
        <table>
          <thead><tr><th>Name</th><th>Category</th><th>Region</th><th>Status</th><th>Approved</th><th>Listings</th><th>Action</th></tr></thead>
          <tbody>
            {providers.map((p) => (
              <tr key={p.id}>
                <td>{p.displayName} {p.isDemo && <DemoTag />}</td>
                <td>{providerTypeLabel(p.type)}</td>
                <td>{p.region}</td>
                <td><StatusPill status={p.status} /></td>
                <td>{p.approvedAt ? `${fmtDate(p.approvedAt)} · ${p.approvedBy}` : '—'}</td>
                <td>{listings.filter((l) => l.providerId === p.id).length}</td>
                <td>
                  {p.status === 'approved' && (
                    <div className="row">
                      <input placeholder="Reason" value={reason[p.id] ?? ''} onChange={(e) => setReason((r) => ({ ...r, [p.id]: e.target.value }))} />
                      <button className="btn btn-danger" onClick={() => {
                        try { api.suspendProvider(p.id, reason[p.id] ?? ''); setError(null); } catch (e) { setError(e instanceof DecisionError ? e.message : 'Error'); }
                      }}>Suspend</button>
                    </div>
                  )}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </Card>
    </>
  );
}

export function Listings() {
  const { listings, providers } = useAdminState();
  const [reason, setReason] = useState<Record<string, string>>({});
  const [error, setError] = useState<string | null>(null);
  const name = (id: string) => providers.find((p) => p.id === id)?.displayName ?? id;
  return (
    <>
      <PageHeader title="Listings" sub="Trips and experiences published by approved providers." />
      {error && <p className="bad">{error}</p>}
      <Card>
        <table>
          <thead><tr><th>Title</th><th>Type</th><th>Provider</th><th>Region</th><th>Price / person</th><th>Group</th><th>Status</th><th>Action</th></tr></thead>
          <tbody>
            {listings.map((l) => (
              <tr key={l.id}>
                <td>{l.title} {l.isDemo && <DemoTag />}</td>
                <td>{l.type.replace('_', ' ')}</td>
                <td>{name(l.providerId)}</td>
                <td>{l.region}</td>
                <td>JOD {l.pricePerPersonJod}</td>
                <td>{l.minGroup}–{l.maxGroup}</td>
                <td><StatusPill status={l.status} />{l.suspendedReason && <div className="muted small">{l.suspendedReason}</div>}</td>
                <td>
                  {l.status === 'published' && (
                    <div className="row">
                      <input placeholder="Reason" value={reason[l.id] ?? ''} onChange={(e) => setReason((r) => ({ ...r, [l.id]: e.target.value }))} />
                      <button className="btn btn-danger" onClick={() => {
                        try { api.setListingSuspended(l.id, true, reason[l.id]); setError(null); } catch (e) { setError(e instanceof DecisionError ? e.message : 'Error'); }
                      }}>Suspend</button>
                    </div>
                  )}
                  {l.status === 'suspended' && <button className="btn btn-secondary" onClick={() => api.setListingSuspended(l.id, false)}>Restore</button>}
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
  return (
    <>
      <PageHeader title="Bookings" sub="Payments are not connected: bookings are “request to book · pay the organizer on the day”. Commission shows what would be owed under the agreed rate." />
      <div className="row filters">
        {STATUSES.map((s) => (
          <button key={s} className={`chip ${filter === s ? 'chip-on' : ''}`} onClick={() => setFilter(s)}>{s.replace(/_/g, ' ')}</button>
        ))}
      </div>
      <Card>
        {rows.length === 0 ? <Empty text="No bookings with this status." /> : (
          <table>
            <thead><tr><th>Ref</th><th>Listing</th><th>Provider</th><th>Date</th><th>Seats</th><th>Gross</th><th>Rate</th><th>Commission</th><th>Status</th></tr></thead>
            <tbody>
              {rows.map((b) => {
                const l = listing(b.listingId);
                const c = commissionFor(b, l, rules);
                return (
                  <tr key={b.id}>
                    <td>{b.ref} {b.isDemo && <DemoTag />}</td>
                    <td>{l?.title ?? b.listingId}</td>
                    <td>{providers.find((p) => p.id === b.providerId)?.displayName}</td>
                    <td>{fmtDate(b.date)}</td>
                    <td>{b.seats}</td>
                    <td>JOD {b.grossJod}</td>
                    <td>{c ? `${c.rateBps / 100}%` : '—'}</td>
                    <td>{c ? `JOD ${c.amountJod.toFixed(2)}` : '—'}</td>
                    <td><StatusPill status={b.status} />{b.disputeOpen && <span className="pill pill-bad" style={{ marginLeft: 6 }}>dispute</span>}</td>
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
      <PageHeader title="Audit log" sub="Append-only: who did what, when, to which record." right={<input placeholder="Search" value={q} onChange={(e) => setQ(e.target.value)} />} />
      <Card>
        <table>
          <thead><tr><th>Time</th><th>Admin</th><th>Action</th><th>Target</th><th>Details</th></tr></thead>
          <tbody>
            {rows.map((a) => (
              <tr key={a.id}><td>{a.at.replace('T', ' ')}</td><td>{a.actor}</td><td>{a.action}</td><td>{a.target}</td><td>{a.details}</td></tr>
            ))}
          </tbody>
        </table>
      </Card>
    </>
  );
}

export function Admins() {
  const { admins, currentAdmin } = useAdminState();
  return (
    <>
      <PageHeader title="Admins & roles" sub="Roles are enforced by the backend. This list is read-only here." />
      <Card>
        <table>
          <thead><tr><th>ID</th><th>Name</th><th>Role</th></tr></thead>
          <tbody>{admins.map((a) => <tr key={a.id}><td>{a.id}</td><td>{a.name}{a.id === currentAdmin.id && ' (you)'}</td><td>{a.role}</td></tr>)}</tbody>
        </table>
      </Card>
    </>
  );
}
