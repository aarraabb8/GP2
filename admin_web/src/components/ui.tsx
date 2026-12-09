import type { ReactNode } from 'react';

const pillTone: Record<string, string> = {
  pending: 'warn', changes_requested: 'warn', requested: 'warn',
  approved: 'ok', published: 'ok', confirmed: 'ok', completed: 'ok',
  rejected: 'bad', suspended: 'bad', declined: 'bad', cancelled_by_tourist: 'muted', cancelled_by_provider: 'bad',
  draft: 'muted',
};

export function StatusPill({ status }: { status: string }) {
  return <span className={`pill pill-${pillTone[status] ?? 'muted'}`}>{status.replace(/_/g, ' ')}</span>;
}

export function DemoTag() {
  return <span className="pill pill-demo">DEMO</span>;
}

export function PageHeader({ title, sub, right }: { title: string; sub?: string; right?: ReactNode }) {
  return (
    <header className="page-header">
      <div>
        <h1>{title}</h1>
        {sub && <p className="muted">{sub}</p>}
      </div>
      {right}
    </header>
  );
}

export function Card({ title, children, className }: { title?: string; children: ReactNode; className?: string }) {
  return (
    <section className={`card ${className ?? ''}`}>
      {title && <h3>{title}</h3>}
      {children}
    </section>
  );
}

export function Empty({ text }: { text: string }) {
  return <p className="empty">{text}</p>;
}

export const fmtDate = (iso?: string) => (iso ? new Date(iso).toLocaleDateString('en-GB', { day: '2-digit', month: 'short', year: 'numeric' }) : '—');

export const providerTypeLabel = (t: string) =>
  t === 'licensed_guide' ? 'Licensed guide' : t === 'business' ? 'Tourism business' : 'Local host';

export const docLabel = (k: string) =>
  ({
    identity: 'National ID',
    mota_guide_licence: 'MoTA guide licence',
    commercial_registration: 'Commercial registration',
    tourism_approval: 'Tourism approval',
    venue_licence: 'Venue licence',
  })[k] ?? k;
