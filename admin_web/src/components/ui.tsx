import { createContext, useCallback, useContext, useEffect, useRef, useState, type ReactNode } from 'react';
import { DecisionError } from '../data/api';

/* ───────────── Status pills ───────────── */

const pillTone: Record<string, string> = {
  pending: 'warn', changes_requested: 'warn', requested: 'warn', open: 'warn', new: 'warn',
  approved: 'ok', published: 'ok', confirmed: 'ok', completed: 'ok', resolved: 'ok', visible: 'ok', done: 'ok',
  rejected: 'bad', suspended: 'bad', declined: 'bad', cancelled_by_provider: 'bad', hidden: 'bad',
  cancelled_by_tourist: 'muted', draft: 'muted',
};

export function StatusPill({ status }: { status: string }) {
  return <span className={`pill pill-${pillTone[status] ?? 'muted'}`}>{status.replace(/_/g, ' ')}</span>;
}

export function DemoTag() {
  return <span className="pill pill-demo" title="Sample record, not real">DEMO</span>;
}

/* ───────────── Icons (inline, 20px, currentColor) ───────────── */

const paths: Record<string, string> = {
  back: 'M15 18l-6-6 6-6',
  chevron: 'M9 6l6 6-6 6',
  home: 'M3 11l9-7 9 7v9a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1z',
  shield: 'M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z M9 12l2 2 4-4',
  users: 'M16 19v-1a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v1 M9 10a3 3 0 1 0 0-6 3 3 0 0 0 0 6z M22 19v-1a4 4 0 0 0-3-3.9 M16 4.1a3 3 0 0 1 0 5.8',
  map: 'M9 4l-6 2v14l6-2 6 2 6-2V4l-6 2z M9 4v14 M15 6v14',
  ticket: 'M3 8a2 2 0 0 0 0 4v4h18v-4a2 2 0 0 1 0-4V4H3z M13 4v12',
  scale: 'M12 3v18 M5 7h14 M5 7l-3 6a3 3 0 0 0 6 0z M19 7l-3 6a3 3 0 0 0 6 0z',
  star: 'M12 3l2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1L3.2 9.5l6.1-.9z',
  chat: 'M4 5h16v11H8l-4 4z',
  pin: 'M12 21s-7-6.3-7-11a7 7 0 0 1 14 0c0 4.7-7 11-7 11z M12 12a2 2 0 1 0 0-4 2 2 0 0 0 0 4z',
  spark: 'M12 3v4 M12 17v4 M3 12h4 M17 12h4 M6 6l2.5 2.5 M15.5 15.5L18 18 M6 18l2.5-2.5 M15.5 8.5L18 6',
  gear: 'M12 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6z M19.4 15a1.7 1.7 0 0 0 .3 1.8l.1.1a2 2 0 1 1-2.8 2.8l-.1-.1a1.7 1.7 0 0 0-2.8 1.2V21a2 2 0 1 1-4 0v-.1a1.7 1.7 0 0 0-2.8-1.2l-.1.1a2 2 0 1 1-2.8-2.8l.1-.1a1.7 1.7 0 0 0-1.2-2.8H3a2 2 0 1 1 0-4h.1a1.7 1.7 0 0 0 1.2-2.8l-.1-.1a2 2 0 1 1 2.8-2.8l.1.1a1.7 1.7 0 0 0 2.8-1.2V3a2 2 0 1 1 4 0v.1a1.7 1.7 0 0 0 2.8 1.2l.1-.1a2 2 0 1 1 2.8 2.8l-.1.1a1.7 1.7 0 0 0 1.2 2.8H21a2 2 0 1 1 0 4h-.1a1.7 1.7 0 0 0-1.5 1.1z',
  list: 'M8 6h13 M8 12h13 M8 18h13 M3 6h.01 M3 12h.01 M3 18h.01',
  key: 'M15 7a4 4 0 1 1-3.9 5H9v2H7v2H4v-3l5.1-5.1A4 4 0 0 1 15 7z',
  check: 'M5 12l5 5L20 7',
  x: 'M6 6l12 12 M18 6L6 18',
};

export function Icon({ name, size = 18 }: { name: keyof typeof paths | string; size?: number }) {
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
      {(paths[name] ?? '').split(' M').map((d, i) => <path key={i} d={i === 0 ? d : `M${d}`} />)}
    </svg>
  );
}

/* ───────────── Layout pieces ───────────── */

export interface Crumb { label: string; href?: string }

export function Breadcrumbs({ items }: { items: Crumb[] }) {
  return (
    <nav className="crumbs" aria-label="Breadcrumb">
      {items.map((c, i) => (
        <span key={i} className="crumb">
          {i > 0 && <Icon name="chevron" size={14} />}
          {c.href && i < items.length - 1 ? <a href={c.href}>{c.label}</a> : <span aria-current={i === items.length - 1 ? 'page' : undefined}>{c.label}</span>}
        </span>
      ))}
    </nav>
  );
}

export function PageHeader({ title, sub, right, back }: { title: string; sub?: string; right?: ReactNode; back?: { href: string; label: string } }) {
  return (
    <header className="page-header">
      <div>
        {back && (
          <a className="back" href={back.href}>
            <Icon name="back" size={16} /> {back.label}
          </a>
        )}
        <h1>{title}</h1>
        {sub && <p className="muted sub">{sub}</p>}
      </div>
      {right && <div className="row">{right}</div>}
    </header>
  );
}

export function Card({ title, children, className, right }: { title?: string; children: ReactNode; className?: string; right?: ReactNode }) {
  return (
    <section className={`card ${className ?? ''}`}>
      {(title || right) && (
        <div className="card-head">
          {title && <h3>{title}</h3>}
          {right}
        </div>
      )}
      {children}
    </section>
  );
}

export function Empty({ text }: { text: string }) {
  return <p className="empty">{text}</p>;
}

export const fmtDate = (iso?: string) =>
  iso ? new Date(iso.length === 10 ? `${iso}T12:00:00` : iso).toLocaleDateString('en-GB', { day: '2-digit', month: 'short', year: 'numeric' }) : '—';

export const providerTypeLabel = (t: string) => (t === 'licensed_guide' ? 'Licensed guide' : t === 'business' ? 'Tourism business' : 'Local host');

export const docLabel = (k: string) =>
  ({ identity: 'National ID', mota_guide_licence: 'MoTA guide licence', commercial_registration: 'Commercial registration', tourism_approval: 'Tourism approval', venue_licence: 'Venue licence' })[k] ?? k;

/* ───────────── Toasts + confirm dialog ───────────── */

interface ToastItem { id: number; text: string; tone: 'ok' | 'bad' }
interface ConfirmReq { title: string; body: string; confirmLabel: string; danger?: boolean; needReason?: boolean; resolve: (reason: string | null) => void }

interface Feedback {
  toast: (text: string, tone?: 'ok' | 'bad') => void;
  /** Resolves with the typed reason ("" when no reason field), or null when cancelled. */
  confirm: (o: Omit<ConfirmReq, 'resolve'>) => Promise<string | null>;
  /** Runs an action, shows success or the rule that blocked it. */
  run: (fn: () => void, success: string) => boolean;
}

const Ctx = createContext<Feedback | null>(null);
export const useFeedback = () => {
  const c = useContext(Ctx);
  if (!c) throw new Error('FeedbackProvider missing');
  return c;
};

export function FeedbackProvider({ children }: { children: ReactNode }) {
  const [toasts, setToasts] = useState<ToastItem[]>([]);
  const [req, setReq] = useState<ConfirmReq | null>(null);
  const [reason, setReason] = useState('');
  const seq = useRef(1);
  const dialogRef = useRef<HTMLDivElement>(null);

  const toast = useCallback((text: string, tone: 'ok' | 'bad' = 'ok') => {
    const id = seq.current++;
    setToasts((t) => [...t, { id, text, tone }]);
    setTimeout(() => setToasts((t) => t.filter((x) => x.id !== id)), 3800);
  }, []);

  const confirm = useCallback((o: Omit<ConfirmReq, 'resolve'>) => new Promise<string | null>((resolve) => { setReason(''); setReq({ ...o, resolve }); }), []);

  const run = useCallback((fn: () => void, success: string) => {
    try { fn(); toast(success); return true; } catch (e) { toast(e instanceof DecisionError ? e.message : 'Something went wrong', 'bad'); return false; }
  }, [toast]);

  const close = (value: string | null) => { req?.resolve(value); setReq(null); };

  useEffect(() => {
    if (!req) return;
    dialogRef.current?.querySelector<HTMLElement>('textarea, button')?.focus();
    const onKey = (e: KeyboardEvent) => { if (e.key === 'Escape') close(null); };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  });

  return (
    <Ctx.Provider value={{ toast, confirm, run }}>
      {children}
      <div className="toasts" role="status" aria-live="polite">
        {toasts.map((t) => (
          <div key={t.id} className={`toast toast-${t.tone}`}><Icon name={t.tone === 'ok' ? 'check' : 'x'} size={16} /> {t.text}</div>
        ))}
      </div>
      {req && (
        <div className="scrim" onClick={() => close(null)}>
          <div className="dialog" role="dialog" aria-modal="true" aria-labelledby="dlg-title" ref={dialogRef} onClick={(e) => e.stopPropagation()}>
            <h3 id="dlg-title">{req.title}</h3>
            <p className="muted">{req.body}</p>
            {req.needReason && <textarea placeholder="Reason (required — recorded in the audit log)" value={reason} onChange={(e) => setReason(e.target.value)} />}
            <div className="row end">
              <button className="btn btn-secondary" onClick={() => close(null)}>Cancel</button>
              <button
                className={`btn ${req.danger ? 'btn-danger-solid' : 'btn-primary'}`}
                disabled={req.needReason && !reason.trim()}
                onClick={() => close(req.needReason ? reason.trim() : '')}
              >{req.confirmLabel}</button>
            </div>
          </div>
        </div>
      )}
    </Ctx.Provider>
  );
}
