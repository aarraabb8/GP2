import { useMemo, useState } from 'react';
import { api, hasExpiredDocument, todayIso, useAdminState, useCan, type Decision } from '../data/api';
import { verificationChecklist } from '../data/types';
import { adminName, Card, DemoTag, docLabel, Empty, fmtDate, Icon, PageHeader, providerTypeLabel, RoleNote, statusLabel, StatusPill, Timeline, useFeedback } from '../components/ui';
import { t } from '../i18n';

const DETAIL_LABELS: Record<string, string> = {
  full_name: 'Full name', contact_name: 'Contact name', phone: 'Phone', email: 'E-mail', service_title: 'Service title',
  service_description: 'Service description', price_jod: 'Price (JOD)', pricing_unit: 'Pricing unit', service_kind: 'Kind of service',
};

export function VerificationQueue() {
  const { providers } = useAdminState();
  const [tab, setTab] = useState<'pending' | 'decided'>('pending');
  const list = providers
    .filter((p) => (tab === 'pending' ? p.status === 'pending' : ['approved', 'rejected', 'changes_requested'].includes(p.status)))
    .sort((a, b) => a.submittedAt.localeCompare(b.submittedAt));
  return (
    <>
      <PageHeader title={t('Verification queue')} sub={t('Oldest first. A provider is visible to tourists only after approval here.')} />
      <div className="row filters">
        <button className={`chip ${tab === 'pending' ? 'chip-on' : ''}`} onClick={() => setTab('pending')}>{t('Waiting')} ({providers.filter((p) => p.status === 'pending').length})</button>
        <button className={`chip ${tab === 'decided' ? 'chip-on' : ''}`} onClick={() => setTab('decided')}>{t('Decided')}</button>
      </div>
      <Card>
        {list.length === 0 ? (
          <Empty text={tab === 'pending' ? t('No applications waiting. New ones appear here when a guide or partner submits documents in the app.') : t('No decisions yet.')} />
        ) : (
          <table>
            <thead><tr><th>{t('Applicant')}</th><th>{t('Category')}</th><th>{t('Region')}</th><th>{t('Submitted')}</th><th>{t('Documents')}</th><th>{t('Status')}</th><th /></tr></thead>
            <tbody>
              {list.map((p) => (
                <tr key={p.id} className="clickable" onClick={() => (location.hash = `review-${p.id}`)}>
                  <td><strong>{p.displayName}</strong> {p.isDemo && <DemoTag />}</td>
                  <td>{providerTypeLabel(p.type)}</td>
                  <td>{p.region}</td>
                  <td className="nowrap">{fmtDate(p.submittedAt)}</td>
                  <td>{p.documents.length}{hasExpiredDocument(p) && <span className="pill pill-bad gap-l">{t('expired')}</span>}</td>
                  <td><StatusPill status={p.status} /></td>
                  <td className="right"><a className="btn btn-secondary btn-sm" href={`#review-${p.id}`} onClick={(e) => e.stopPropagation()}>{p.status === 'pending' ? t('Review') : t('Open')} <Icon name="chevron" size={14} /></a></td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </Card>
    </>
  );
}

export function ApplicationReview({ id }: { id: string }) {
  const { providers, audit, admins, actorNames, mode } = useAdminState();
  const allowed = useCan('verify');
  const { run, confirm } = useFeedback();
  const p = providers.find((x) => x.id === id);
  const checklist = verificationChecklist(p?.type ?? 'business');
  const [checks, setChecks] = useState<boolean[]>(() => checklist.map(() => false));
  const [reason, setReason] = useState('');
  const history = useMemo(() => audit.filter((a) => a.target.startsWith(`provider/${id}`)), [audit, id]);
  if (!p) return <Empty text={t('Application not found.')} />;
  const expired = hasExpiredDocument(p);
  const open = p.status === 'pending' && allowed;
  const done = checks.filter(Boolean).length;

  const act = async (d: Decision) => {
    if (d === 'reject') {
      const ok = await confirm({ title: t('Reject this application?'), body: mode === 'live' ? t('The reason is saved with the application. The applicant cannot publish anything.') : t('The applicant is told the reason and cannot publish anything. They can apply again later.'), confirmLabel: t('Reject'), danger: true });
      if (ok === null) return;
    }
    run(() => api.decide(p.id, d, { reason, checklist: checks.slice(0, checklist.length) }), d === 'approve' ? t('Approved — the provider is now visible to tourists') : d === 'reject' ? t('Rejected — reason queued for the applicant') : t('Changes requested — reason queued for the applicant'));
  };

  return (
    <>
      <PageHeader
        back={{ href: '#verification', label: t('Verification queue') }}
        title={p.displayName}
        sub={`${providerTypeLabel(p.type)} · ${t('submitted')} ${fmtDate(p.submittedAt)} · ${p.region} · ${p.languages.join(', ')}`}
        right={<><StatusPill status={p.status} />{p.isDemo && <DemoTag />}</>}
      />
      <RoleNote allowed={allowed} />
      <div className="cols">
        <Card title={t('Documents')} className="grow">
          <p className="muted small">{mode === 'live' ? t('Private files the applicant uploaded. Each link stops working after one minute. Open every file before you approve.') : t('Private storage. Each view is written to the audit log. In demo mode no file is stored.')}</p>
          <div className="docs">
            {p.documents.length === 0 && <Empty text={t('No documents on the server for this applicant.')} />}
            {p.documents.map((d) => {
              const exp = d.expiresOn !== undefined && d.expiresOn < todayIso();
              return (
                <div className={`doc ${exp ? 'doc-bad' : ''}`} key={d.storageRef || d.kind}>
                  <div className="doc-preview"><Icon name="shield" size={28} /></div>
                  <strong>{docLabel(d.kind)}</strong>
                  {d.number && <span className="small">{t('No.')} {d.number}</span>}
                  <span className="muted small">{t('Uploaded')} {fmtDate(d.uploadedAt)}</span>
                  {d.expiresOn && <span className={`small ${exp ? 'bad strong' : ''}`}>{exp ? t('Expired') : t('Expires')} {fmtDate(d.expiresOn)}</span>}
                  {(mode !== 'live' || d.storageRef) && <button className="btn btn-ghost btn-sm" disabled={!allowed} onClick={() => run(() => api.viewDocument(p.id, mode === 'live' ? d.storageRef : d.kind), mode === 'live' ? t('Document opened in a new tab') : t('Document view logged'))}>{t('View document')}</button>}
                </div>
              );
            })}
          </div>
          {Object.keys(p.details ?? {}).length > 0 && (
            <>
              <h3>{t('Details from the application')}</h3>
              <p className="muted small">{t('Typed by the applicant. Not verified.')}</p>
              <table><tbody>{Object.entries(p.details!).map(([k, v]) => (
                <tr key={k}><td>{t(DETAIL_LABELS[k] ?? k)}</td><td>{v}</td></tr>
              ))}</tbody></table>
            </>
          )}
        </Card>
        <Card title={t('Decision')} className="side" right={<span className="muted small">{done}/{checklist.length} {t('checked')}</span>}>
          <div className="progress"><span style={{ width: `${(done / checklist.length) * 100}%` }} /></div>
          {checklist.map((label, i) => (
            <label className={`check ${checks[i] ? 'check-on' : ''}`} key={label}>
              <input type="checkbox" checked={checks[i]} disabled={!open} onChange={(e) => setChecks((c) => c.map((v, j) => (j === i ? e.target.checked : v)))} />
              {t(label)}
            </label>
          ))}
          {expired && <p className="alert alert-bad small">{t('A document is expired. Approval is blocked — request changes.')}</p>}
          <textarea aria-label={t('Reason')} placeholder={mode === 'live' ? t('Reason (required to reject — sent to the applicant)') : t('Reason (required for changes or rejection — sent to the applicant)')} value={reason} onChange={(e) => setReason(e.target.value)} disabled={!open} />
          <div className="row">
            <button className="btn btn-primary" disabled={!open || expired || done < checklist.length} onClick={() => act('approve')}><Icon name="check" size={16} /> {t('Approve')}</button>
            {mode !== 'live' && <button className="btn btn-secondary" disabled={!open || !reason.trim()} onClick={() => act('request_changes')}>{t('Request changes')}</button>}
            <button className="btn btn-danger" disabled={!open || !reason.trim()} onClick={() => act('reject')}>{t('Reject')}</button>
          </div>
          {p.status !== 'pending' && <p className="alert small">{t('Decision recorded')}: <strong>{statusLabel(p.status)}</strong>{p.approvedAt ? ` · ${fmtDate(p.approvedAt)} · ${adminName(p.approvedBy ?? '', admins)}` : ''}{p.lastDecisionReason ? ` — “${p.lastDecisionReason}”` : ''}</p>}
        </Card>
      </div>
      <Card title={t('Verification history')}>
        <Timeline empty={t('Submitted — no admin action yet.')} items={history.map((h) => ({ at: h.at, title: <><code>{h.action}</code> · {adminName(h.actor, admins, actorNames)}</>, detail: h.details }))} />
      </Card>
    </>
  );
}
