import { useEffect, useState } from 'react';
import { api, useAdminState } from './data/api';
import { Breadcrumbs, FeedbackProvider, Icon, type Crumb } from './components/ui';
import { ApplicationReview, VerificationQueue } from './pages/Verification';
import { Admins, AuditLog, BookingDetail, Bookings, Listings, Overview, ProviderDetail, Providers } from './pages/Other';
import { AiEvaluation, Disputes, FeedbackPage, Notifications, Places, Reviews, Settings } from './pages/More';
import { setLang, t, useLang } from './i18n';
import { Experiences } from './pages/Experiences';
import { Activities, FoodAndRides, Reports, Rewards } from './pages/Services';
import { Impact } from './pages/Impact';
import { SignIn } from './pages/SignIn';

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
    { id: 'activities', label: 'Groups & activities', icon: 'users' },
    { id: 'services', label: 'Cooks & rides', icon: 'ticket' },
    { id: 'experiences', label: 'Experience requests', icon: 'chat' },
    { id: 'rewards', label: 'Rewards', icon: 'star' },
    { id: 'impact', label: 'Local impact', icon: 'users' },
    { id: 'disputes', label: 'Disputes', icon: 'scale' },
    { id: 'reports', label: 'Problem reports', icon: 'chat' },
    { id: 'reviews', label: 'Reviews', icon: 'star' },
  ] },
  { title: 'Content', items: [
    { id: 'places', label: 'Places & sources', icon: 'pin' },
    { id: 'ai', label: 'Planner evaluation', icon: 'spark' },
    { id: 'feedback', label: 'App feedback', icon: 'chat' },
  ] },
  { title: 'Platform', items: [
    { id: 'notifications', label: 'Notifications', icon: 'bell' },
    { id: 'settings', label: 'Policy settings', icon: 'gear' },
    { id: 'audit', label: 'Audit log', icon: 'list' },
    { id: 'admins', label: 'Admins & roles', icon: 'key' },
  ] },
];

const LABEL: Record<string, string> = Object.fromEntries(GROUPS.flatMap((g) => g.items.map((i) => [i.id, i.label])));

/** Detail routes: <prefix><id> → the section it lives under. */
const DETAIL: [prefix: string, section: string][] = [['review-', 'verification'], ['provider-', 'providers'], ['booking-', 'bookings']];

const readHash = () => (location.hash.replace(/^#/, '') || 'overview');

export default function App() {
  const s = useAdminState();
  const lang = useLang();
  const [route, setRoute] = useState(readHash);

  useEffect(() => {
    const on = () => { setRoute(readHash()); window.scrollTo({ top: 0 }); };
    window.addEventListener('hashchange', on);
    return () => window.removeEventListener('hashchange', on);
  }, []);

  useEffect(() => {
    document.documentElement.lang = lang;
    document.documentElement.dir = lang === 'ar' ? 'rtl' : 'ltr';
  }, [lang]);

  const detail = DETAIL.find(([prefix]) => route.startsWith(prefix));
  const section = detail ? detail[1] : route in LABEL ? route : 'overview';
  const detailId = detail ? route.slice(detail[0].length) : null;

  if (s.mode === 'live' && s.auth !== 'admin') {
    if (s.auth === 'checking' && s.currentAdmin.id) return <div className="signin"><p className="muted">{t('Checking your account…')}</p></div>;
    return <FeedbackProvider key={lang}><SignIn /></FeedbackProvider>;
  }

  const crumbs: Crumb[] = [{ label: t('Admin'), href: '#overview' }];
  if (section !== 'overview') crumbs.push({ label: t(LABEL[section]), href: `#${section}` });
  if (detailId && detail) {
    if (detail[0] === 'booking-') crumbs.push({ label: s.bookings.find((b) => b.id === detailId)?.ref ?? detailId });
    else {
      const p = s.providers.find((x) => x.id === detailId);
      crumbs.push({ label: detail[0] === 'review-' ? `${t('Review')} · ${p?.displayName ?? detailId}` : p?.displayName ?? detailId });
    }
  }

  const services = s.services && s.services !== 'missing' ? s.services : undefined;
  const waiting = (rows: Record<string, any>[] | undefined, key: string, value: string) => (rows ?? []).filter((r) => r[key] === value).length;
  const badge: Record<string, number> = {
    listings: s.listings.filter((l) => l.status === 'draft').length,
    activities: waiting(services?.groups, 'status', 'pending') + waiting(services?.activities, 'status', 'pending'),
    services: waiting(services?.rideOffers, 'review_status', 'pending'),
    reports: waiting(services?.reports, 'status', 'open'),
    verification: s.providers.filter((p) => p.status === 'pending').length,
    disputes: s.disputes.filter((d) => d.status === 'open').length,
    reviews: s.reviews.filter((r) => r.reported).length,
    feedback: s.feedback.filter((f) => f.status === 'new').length,
    notifications: s.notices.length,
  };

  return (
    <FeedbackProvider key={lang}>
      <div className="shell">
        <aside className="sidebar">
          <a className="brand" href="#overview">JordanSide <span>{t('Admin')}</span></a>
          <nav aria-label={t('Admin sections')}>
            {GROUPS.map((g) => (
              <div className="nav-group" key={g.title || 'top'}>
                {g.title && <div className="nav-title">{t(g.title)}</div>}
                {g.items.map((i) => (
                  <a key={i.id} href={`#${i.id}`} className={`nav ${section === i.id ? 'nav-on' : ''}`} aria-current={section === i.id ? 'page' : undefined}>
                    <Icon name={i.icon} size={18} />
                    <span className="nav-l">{t(i.label)}</span>
                    {badge[i.id] > 0 && <span className={`badge ${i.id === 'notifications' ? 'badge-soft' : ''}`}>{badge[i.id]}</span>}
                  </a>
                ))}
              </div>
            ))}
          </nav>
          <div className="who">
            <div className="who-avatar">{s.currentAdmin.name.slice(5, 6) || s.currentAdmin.name.slice(0, 1)}</div>
            <div className="who-text">
              <div>{s.currentAdmin.name}</div>
              {s.mode === 'demo' ? (
                <label className="who-role">
                  <span className="sr">{t('Role (demo)')}</span>
                  <select value={s.currentAdmin.id} onChange={(e) => api.switchAdmin(e.target.value)} title={t('Demo only: see what each role can do')}>
                    {s.admins.map((a) => <option key={a.id} value={a.id}>{t(a.role)} · {t('demo')}</option>)}
                  </select>
                </label>
              ) : (
                <button className="btn btn-ghost btn-sm" onClick={() => void api.signOut?.()}>{t('Sign out')}</button>
              )}
            </div>
          </div>
        </aside>
        <main className="main" id="main">
          <div className="topbar">
            <Breadcrumbs items={crumbs} />
            <div className="row">
              <button className="btn btn-ghost btn-sm" onClick={() => setLang(lang === 'ar' ? 'en' : 'ar')} lang={lang === 'ar' ? 'en' : 'ar'}>
                <Icon name="globe" size={16} /> {lang === 'ar' ? 'English' : 'العربية'}
              </button>
              {s.mode === 'live' && (
                <button className="btn btn-ghost btn-sm" disabled={s.loading} onClick={() => void api.refresh?.()} title={s.loadedAt ? `${t('Last loaded')} ${new Date(s.loadedAt).toLocaleTimeString()}` : undefined}>
                  {s.loading ? t('Loading…') : t('Refresh')}
                </button>
              )}
              {s.mode === 'demo' && <span className="demo-flag" title={t('Not connected to the JordanSide backend. Changes reset on reload.')}>{t('DEMO DATA')}</span>}
            </div>
          </div>
          {s.mode === 'demo' && section === 'overview' && (
            <div className="alert alert-warn">{t('DEMO data — not connected to the JordanSide backend. Changes live in this browser tab only and reset on reload. No real people, licences or payments.')}</div>
          )}
          {s.mode === 'live' && (s.loadErrors?.length ?? 0) > 0 && (
            <div className="alert alert-warn">
              <strong>{t('The server did not send these lists, so they show as empty:')}</strong>
              <ul className="plain small">{s.loadErrors!.map((e) => <li key={e}>{e}</li>)}</ul>
            </div>
          )}
          {section === 'overview' && <Overview />}
          {section === 'verification' && (detailId ? <ApplicationReview key={detailId} id={detailId} /> : <VerificationQueue />)}
          {section === 'providers' && (detailId ? <ProviderDetail key={detailId} id={detailId} /> : <Providers />)}
          {section === 'bookings' && (detailId ? <BookingDetail key={detailId} id={detailId} /> : <Bookings />)}
          {section === 'listings' && <Listings />}
          {section === 'activities' && <Activities />}
          {section === 'services' && <FoodAndRides />}
          {section === 'experiences' && <Experiences />}
          {section === 'reports' && <Reports />}
          {section === 'rewards' && <Rewards />}
          {section === 'impact' && <Impact />}
          {section === 'disputes' && <Disputes />}
          {section === 'reviews' && <Reviews />}
          {section === 'places' && <Places />}
          {section === 'ai' && <AiEvaluation />}
          {section === 'feedback' && <FeedbackPage />}
          {section === 'notifications' && <Notifications />}
          {section === 'settings' && <Settings />}
          {section === 'audit' && <AuditLog />}
          {section === 'admins' && <Admins />}
        </main>
      </div>
    </FeedbackProvider>
  );
}
