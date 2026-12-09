import { useEffect, useState } from 'react';
import { useAdminState } from './data/api';
import { Breadcrumbs, FeedbackProvider, Icon, type Crumb } from './components/ui';
import { ApplicationReview, VerificationQueue } from './pages/Verification';
import { Admins, AuditLog, Bookings, Listings, Overview, ProviderDetail, Providers } from './pages/Other';
import { AiEvaluation, Disputes, FeedbackPage, Places, Reviews, Settings } from './pages/More';

/** Sidebar, grouped by job. `id` is the URL hash (#providers). */
const GROUPS: { title: string; items: { id: string; label: string; icon: string }[] }[] = [
  { title: '', items: [{ id: 'overview', label: 'Overview', icon: 'home' }] },
  { title: 'People', items: [
    { id: 'verification', label: 'Verification queue', icon: 'shield' },
    { id: 'providers', label: 'Providers', icon: 'users' },
  ] },
  { title: 'Marketplace', items: [
    { id: 'listings', label: 'Listings', icon: 'map' },
    { id: 'bookings', label: 'Bookings', icon: 'ticket' },
    { id: 'disputes', label: 'Disputes', icon: 'scale' },
    { id: 'reviews', label: 'Reviews', icon: 'star' },
  ] },
  { title: 'Content', items: [
    { id: 'places', label: 'Places & sources', icon: 'pin' },
    { id: 'ai', label: 'Planner evaluation', icon: 'spark' },
    { id: 'feedback', label: 'App feedback', icon: 'chat' },
  ] },
  { title: 'Platform', items: [
    { id: 'settings', label: 'Policy settings', icon: 'gear' },
    { id: 'audit', label: 'Audit log', icon: 'list' },
    { id: 'admins', label: 'Admins & roles', icon: 'key' },
  ] },
];

const LABEL: Record<string, string> = Object.fromEntries(GROUPS.flatMap((g) => g.items.map((i) => [i.id, i.label])));

const readHash = () => (location.hash.replace(/^#/, '') || 'overview');

export default function App() {
  const s = useAdminState();
  const [route, setRoute] = useState(readHash);

  useEffect(() => {
    const on = () => { setRoute(readHash()); window.scrollTo({ top: 0 }); };
    window.addEventListener('hashchange', on);
    return () => window.removeEventListener('hashchange', on);
  }, []);

  // Detail routes: review-<id>, provider-<id>
  const [section, detailId] = route.startsWith('review-')
    ? ['verification', route.slice(7)]
    : route.startsWith('provider-') ? ['providers', route.slice(9)] : [route in LABEL ? route : 'overview', null];

  const crumbs: Crumb[] = [{ label: 'Admin', href: '#overview' }];
  if (section !== 'overview') crumbs.push({ label: LABEL[section], href: `#${section}` });
  if (detailId) {
    const p = s.providers.find((x) => x.id === detailId);
    crumbs.push({ label: route.startsWith('review-') ? `Review · ${p?.displayName ?? detailId}` : p?.displayName ?? detailId });
  }

  const badge: Record<string, number> = {
    verification: s.providers.filter((p) => p.status === 'pending').length,
    disputes: s.disputes.filter((d) => d.status === 'open').length,
    reviews: s.reviews.filter((r) => r.reported).length,
    feedback: s.feedback.filter((f) => f.status === 'new').length,
  };

  return (
    <FeedbackProvider>
      <div className="shell">
        <aside className="sidebar">
          <a className="brand" href="#overview">JordanSide <span>Admin</span></a>
          <nav aria-label="Admin sections">
            {GROUPS.map((g) => (
              <div className="nav-group" key={g.title || 'top'}>
                {g.title && <div className="nav-title">{g.title}</div>}
                {g.items.map((i) => (
                  <a key={i.id} href={`#${i.id}`} className={`nav ${section === i.id ? 'nav-on' : ''}`} aria-current={section === i.id ? 'page' : undefined}>
                    <Icon name={i.icon} size={18} />
                    <span className="nav-l">{i.label}</span>
                    {badge[i.id] > 0 && <span className="badge">{badge[i.id]}</span>}
                  </a>
                ))}
              </div>
            ))}
          </nav>
          <div className="who">
            <div className="who-avatar">{s.currentAdmin.name.slice(0, 1)}</div>
            <div>
              <div>{s.currentAdmin.name}</div>
              <div className="who-role">{s.currentAdmin.role}</div>
            </div>
          </div>
        </aside>
        <main className="main">
          <div className="topbar">
            <Breadcrumbs items={crumbs} />
            {s.mode === 'demo' && <span className="demo-flag" title="Not connected to the JordanSide backend. Changes reset on reload.">DEMO DATA</span>}
          </div>
          {s.mode === 'demo' && section === 'overview' && (
            <div className="alert alert-warn">DEMO data — not connected to the JordanSide backend. Changes live in this browser tab only and reset on reload. No real people, licences or payments.</div>
          )}
          {section === 'overview' && <Overview />}
          {section === 'verification' && (detailId ? <ApplicationReview key={detailId} id={detailId} /> : <VerificationQueue />)}
          {section === 'providers' && (detailId ? <ProviderDetail id={detailId} /> : <Providers />)}
          {section === 'listings' && <Listings />}
          {section === 'bookings' && <Bookings />}
          {section === 'disputes' && <Disputes />}
          {section === 'reviews' && <Reviews />}
          {section === 'places' && <Places />}
          {section === 'ai' && <AiEvaluation />}
          {section === 'feedback' && <FeedbackPage />}
          {section === 'settings' && <Settings />}
          {section === 'audit' && <AuditLog />}
          {section === 'admins' && <Admins />}
        </main>
      </div>
    </FeedbackProvider>
  );
}
