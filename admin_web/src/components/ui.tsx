import { createContext, useCallback, useContext, useEffect, useRef, useState, type ReactNode } from 'react';
import { api, DecisionError, useCan } from '../data/api';
import { downloadCsv, type Cell } from '../csv';
import { getLang, t } from '../i18n';

/* ───────────── Status pills ───────────── */

const pillTone: Record<string, string> = {
  pending: 'warn', changes_requested: 'warn', requested: 'warn', open: 'warn', new: 'warn', queued: 'warn',
  approved: 'ok', published: 'ok', confirmed: 'ok', completed: 'ok', resolved: 'ok', visible: 'ok', done: 'ok',
  rejected: 'bad', suspended: 'bad', declined: 'bad', cancelled_by_provider: 'bad', hidden: 'bad',
  cancelled_by_tourist: 'muted', draft: 'muted',
  removed: 'bad', offer_chosen: 'ok', offer_waiting: 'warn',
};

export const statusLabel = (status: string) => t(status.replace(/_/g, ' '));

export function StatusPill({ status }: { status: string }) {
  return <span className={`pill pill-${pillTone[status] ?? 'muted'}`}>{statusLabel(status)}</span>;
}

export function DemoTag() {
  return <span className="pill pill-demo" title={t('Sample record, not real')}>DEMO</span>;
}

/* ───────────── Icons (inline, currentColor) ───────────── */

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
  bell: 'M6 16V11a6 6 0 1 1 12 0v5l2 2H4z M10 21h4',
  download: 'M12 4v11 M7 10l5 5 5-5 M5 20h14',
  globe: 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18z M3 12h18 M12 3c2.5 2.7 3.8 5.7 3.8 9s-1.3 6.3-3.8 9 M12 3C9.5 5.7 8.2 8.7 8.2 12s1.3 6.3 3.8 9',
  lock: 'M6 11h12v10H6z M8 11V8a4 4 0 0 1 8 0v3',
};

/** Arrows point "forward"/"back" in reading order, so they mirror in Arabic. */
const directional = new Set(['back', 'chevron']);

export function Icon({ name, size = 18 }: { name: keyof typeof paths | string; size?: number }) {
  return (
    <svg className={directional.has(name) ? 'flip' : undefined} width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
      {(paths[name] ?? '').split(' M').map((d, i) => <path key={i} d={i === 0 ? d : `M${d}`} />)}
    </svg>
  );
}

/* ───────────── Layout pieces ───────────── */

export interface Crumb { label: string; href?: string }

export function Breadcrumbs({ items }: { items: Crumb[] }) {
  return (
    <nav className="crumbs" aria-label={t('Breadcrumb')}>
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
          {right && <div className="row">{right}</div>}
        </div>
      )}
      {children}
    </section>
  );
}

export function Empty({ text }: { text: string }) {
  return <p className="empty">{text}</p>;
}

/** Note shown when the current role can't use a page's actions. */
export function RoleNote({ allowed }: { allowed: boolean }) {
  if (allowed) return null;
  return <p className="alert small"><Icon name="lock" size={14} /> {t('Your role can view this page but not change it.')}</p>;
}

const locale = () => (getLang() === 'ar' ? 'ar-JO-u-nu-latn' : 'en-GB');

export const fmtDate = (iso?: string) =>
  iso ? new Date(iso.length === 10 ? `${iso}T12:00:00` : iso).toLocaleDateString(locale(), { day: '2-digit', month: 'short', year: 'numeric' }) : '—';

export const fmtDateTime = (iso: string) =>
  new Date(iso).toLocaleString(locale(), { day: '2-digit', month: 'short', hour: '2-digit', minute: '2-digit' });

export const providerTypeLabel = (ty: string) => t(ty === 'licensed_guide' ? 'Licensed guide' : ty === 'business' ? 'Tourism business' : ty === 'transport' ? 'Transport provider' : ty === 'food' ? 'Food provider' : 'Local host');

export const docLabel = (k: string) =>
  t(({ identity: 'National ID', mota_guide_licence: 'MoTA guide licence', commercial_registration: 'Commercial registration', tourism_approval: 'Tourism approval', venue_licence: 'Venue licence', 'national id': 'National ID', 'portfolio photos or videos': 'Portfolio photos or videos', certifications: 'Certifications', 'tourist guide licence': 'Tourist guide licence', 'driver license': 'Driver license', 'vehicle registration': 'Vehicle registration', 'vehicle insurance': 'Vehicle insurance', 'business registration': 'Business registration', 'food safety certificate': 'Food safety certificate' } as Record<string, string>)[k] ?? k);

export const adminName = (id: string, admins: { id: string; name: string }[], others?: Record<string, string>) => admins.find((a) => a.id === id)?.name ?? others?.[id] ?? id;

/* ───────────── Timeline ───────────── */

export interface TimelineItem { at: string; title: ReactNode; detail?: ReactNode; tone?: 'ok' | 'warn' | 'bad' | 'muted' }

export function Timeline({ items, empty }: { items: TimelineItem[]; empty: string }) {
  if (items.length === 0) return <Empty text={empty} />;
  return (
    <ol className="tl">
      {items.map((it, i) => (
        <li key={i} className={`tl-${it.tone ?? 'muted'}`}>
          <span className="tl-dot" aria-hidden="true" />
          <div>
            <div className="tl-title">{it.title}</div>
            {it.detail && <div className="small muted">{it.detail}</div>}
          </div>
          <time className="small muted nowrap" dateTime={it.at}>{it.at.length > 10 ? fmtDateTime(it.at) : fmtDate(it.at)}</time>
        </li>
      ))}
    </ol>
  );
}

/* ───────────── Bar chart (one series, values labelled) ───────────── */

export function BarChart({ rows, unit = '' }: { rows: { label: string; value: number; href?: string }[]; unit?: string }) {
  const max = Math.max(1, ...rows.map((r) => r.value));
  return (
    <div className="bars" role="table">
      {rows.map((r) => {
        const inner = (
          <>
            <span className="bar-l" role="cell">{r.label}</span>
            <span className="bar-track" role="cell" aria-hidden="true"><span className="bar-fill" style={{ width: `${(r.value / max) * 100}%` }} /></span>
            <span className="bar-v" role="cell">{unit}{r.value}</span>
          </>
        );
        return r.href
          ? <a key={r.label} className="bar-row" role="row" href={r.href} title={`${r.label}: ${unit}${r.value}`}>{inner}</a>
          : <div key={r.label} className="bar-row" role="row" title={`${r.label}: ${unit}${r.value}`}>{inner}</div>;
      })}
    </div>
  );
}

/* ───────────── CSV export button ───────────── */

export function ExportButton({ kind, header, rows }: { kind: string; header: string[]; rows: () => Cell[][] }) {
  const allowed = useCan('export');
  const { run } = useFeedback();
  const go = () => {
    const data = rows();
    run(() => {
      api.logExport(kind, data.length);
      downloadCsv(`jordanside-${kind}-DEMO-${new Date().toISOString().slice(0, 10)}.csv`, header, data);
    }, t('CSV downloaded ({n} rows)', { n: data.length }));
  };
  return (
    <button className="btn btn-secondary btn-sm" onClick={go} disabled={!allowed} title={allowed ? t('Download as CSV (Excel opens it)') : t('Your role cannot do this')}>
      <Icon name="download" size={14} /> {t('Export CSV')}
    </button>
  );
}

/* ───────────── Toasts + confirm dialog ───────────── */

interface ToastItem { id: number; text: string; tone: 'ok' | 'bad' }
interface ConfirmReq { title: string; body: string; confirmLabel: string; danger?: boolean; needReason?: boolean; reasonLabel?: string; resolve: (reason: string | null) => void }

interface FeedbackCtx {
  toast: (text: string, tone?: 'ok' | 'bad') => void;
  /** Resolves with the typed reason ("" when no reason field), or null when cancelled. */
  confirm: (o: Omit<ConfirmReq, 'resolve'>) => Promise<string | null>;
  /** Runs an action, shows success or the rule that blocked it. */
  run: (fn: () => void | Promise<unknown>, success: string) => boolean;
}

const Ctx = createContext<FeedbackCtx | null>(null);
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
    setToasts((x) => [...x, { id, text, tone }]);
    setTimeout(() => setToasts((x) => x.filter((y) => y.id !== id)), 3800);
  }, []);

  const confirm = useCallback((o: Omit<ConfirmReq, 'resolve'>) => new Promise<string | null>((resolve) => { setReason(''); setReq({ ...o, resolve }); }), []);

  const fail = useCallback((e: unknown) => toast(e instanceof DecisionError ? t(e.message) : t('Something went wrong'), 'bad'), [toast]);
  const run = useCallback((fn: () => void | Promise<unknown>, success: string) => {
    try {
      const r = fn();
      // Live server: the toast waits for the server's answer.
      if (r instanceof Promise) { r.then(() => toast(success), fail); return true; }
      toast(success);
      return true;
    } catch (e) { fail(e); return false; }
  }, [toast, fail]);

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
        {toasts.map((x) => (
          <div key={x.id} className={`toast toast-${x.tone}`}><Icon name={x.tone === 'ok' ? 'check' : 'x'} size={16} /> {x.text}</div>
        ))}
      </div>
      {req && (
        <div className="scrim" onClick={() => close(null)}>
          <div className="dialog" role="dialog" aria-modal="true" aria-labelledby="dlg-title" ref={dialogRef} onClick={(e) => e.stopPropagation()}>
            <h3 id="dlg-title">{req.title}</h3>
            <p className="muted">{req.body}</p>
            {req.needReason && <textarea aria-label={req.reasonLabel ?? t('Reason')} placeholder={req.reasonLabel ?? t('Reason (required — recorded in the audit log)')} value={reason} onChange={(e) => setReason(e.target.value)} />}
            <div className="row end">
              <button className="btn btn-secondary" onClick={() => close(null)}>{t('Cancel')}</button>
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
