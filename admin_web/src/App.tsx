import { useState } from 'react';
import { useAdminState } from './data/api';
import { ApplicationReview, VerificationQueue } from './pages/Verification';
import { Admins, AuditLog, Bookings, Listings, Overview, Providers } from './pages/Other';

type Page = 'overview' | 'verification' | 'providers' | 'listings' | 'bookings' | 'audit' | 'admins';

const NAV: [Page, string][] = [
  ['overview', 'Overview'],
  ['verification', 'Verification queue'],
  ['providers', 'Providers'],
  ['listings', 'Listings'],
  ['bookings', 'Bookings'],
  ['audit', 'Audit log'],
  ['admins', 'Admins & roles'],
];

export default function App() {
  const s = useAdminState();
  const [page, setPage] = useState<Page>('overview');
  const [reviewId, setReviewId] = useState<string | null>(null);
  const pending = s.providers.filter((p) => p.status === 'pending').length;
  const go = (p: string) => { setPage(p as Page); setReviewId(null); };

  return (
    <div className="shell">
      <aside className="sidebar">
        <div className="brand">JordanSide <span>Admin</span></div>
        <nav>
          {NAV.map(([id, label]) => (
            <button key={id} className={`nav ${page === id ? 'nav-on' : ''}`} onClick={() => go(id)}>
              {label}{id === 'verification' && pending > 0 && <span className="badge">{pending}</span>}
            </button>
          ))}
        </nav>
        <div className="who">
          <div>{s.currentAdmin.name}</div>
          <div className="muted small">{s.currentAdmin.role}</div>
        </div>
      </aside>
      <main className="main">
        {s.mode === 'demo' && (
          <div className="demo-banner">
            DEMO data — not connected to the JordanSide backend. Changes live in this browser tab only and reset on reload. No real people, licences or payments.
          </div>
        )}
        {page === 'overview' && <Overview go={go} />}
        {page === 'verification' && (reviewId
          ? <ApplicationReview id={reviewId} back={() => setReviewId(null)} />
          : <VerificationQueue open={setReviewId} />)}
        {page === 'providers' && <Providers />}
        {page === 'listings' && <Listings />}
        {page === 'bookings' && <Bookings />}
        {page === 'audit' && <AuditLog />}
        {page === 'admins' && <Admins />}
      </main>
    </div>
  );
}
