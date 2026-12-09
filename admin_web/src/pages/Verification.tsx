import { useMemo, useState } from 'react';
import { api, hasExpiredDocument, todayIso, useAdminState, type Decision } from '../data/api';
import { VERIFICATION_CHECKLIST } from '../data/types';
import { Card, DemoTag, docLabel, Empty, fmtDate, Icon, PageHeader, providerTypeLabel, StatusPill, useFeedback } from '../components/ui';

export function VerificationQueue() {
  const { providers } = useAdminState();
  const [tab, setTab] = useState<'pending' | 'decided'>('pending');
  const list = providers
    .filter((p) => (tab === 'pending' ? p.status === 'pending' : ['approved', 'rejected', 'changes_requested'].includes(p.status)))
    .sort((a, b) => a.submittedAt.localeCompare(b.submittedAt));
  return (
    <>
      <PageHeader title="Verification queue" sub="Oldest first. A provider is visible to tourists only after approval here." />
      <div className="row filters">
        <button className={`chip ${tab === 'pending' ? 'chip-on' : ''}`} onClick={() => setTab('pending')}>Waiting ({providers.filter((p) => p.status === 'pending').length})</button>
        <button className={`chip ${tab === 'decided' ? 'chip-on' : ''}`} onClick={() => setTab('decided')}>Decided</button>
      </div>
      <Card>
        {list.length === 0 ? (
          <Empty text={tab === 'pending' ? 'No applications waiting. New ones appear here when a guide or partner submits documents in the app.' : 'No decisions yet.'} />
        ) : (
          <table>
            <thead><tr><th>Applicant</th><th>Category</th><th>Region</th><th>Submitted</th><th>Documents</th><th>Status</th><th /></tr></thead>
            <tbody>
              {list.map((p) => (
                <tr key={p.id} className="clickable" onClick={() => (location.hash = `review-${p.id}`)}>
                  <td><strong>{p.displayName}</strong> {p.isDemo && <DemoTag />}</td>
                  <td>{providerTypeLabel(p.type)}</td>
                  <td>{p.region}</td>
                  <td className="nowrap">{fmtDate(p.submittedAt)}</td>
                  <td>{p.documents.length}{hasExpiredDocument(p) && <span className="pill pill-bad gap-l">expired</span>}</td>
                  <td><StatusPill status={p.status} /></td>
                  <td className="right"><a className="btn btn-secondary btn-sm" href={`#review-${p.id}`} onClick={(e) => e.stopPropagation()}>{p.status === 'pending' ? 'Review' : 'Open'} <Icon name="chevron" size={14} /></a></td>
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
  const { providers, audit } = useAdminState();
  const { run, confirm } = useFeedback();
  const p = providers.find((x) => x.id === id);
  const [checks, setChecks] = useState<boolean[]>(() => VERIFICATION_CHECKLIST.map(() => false));
  const [reason, setReason] = useState('');
  const history = useMemo(() => audit.filter((a) => a.target.startsWith(`provider/${id}`)), [audit, id]);
  if (!p) return <Empty text="Application not found." />;
  const expired = hasExpiredDocument(p);
  const open = p.status === 'pending';
  const done = checks.filter(Boolean).length;

  const act = async (d: Decision) => {
    if (d === 'reject') {
      const ok = await confirm({ title: 'Reject this application?', body: 'The applicant is told the reason and cannot publish anything. They can apply again later.', confirmLabel: 'Reject', danger: true });
      if (ok === null) return;
    }
    run(() => api.decide(p.id, d, { reason, checklist: checks }), d === 'approve' ? 'Approved — the provider is now visible to tourists' : d === 'reject' ? 'Rejected — reason sent' : 'Changes requested — reason sent');
  };

  return (
    <>
      <PageHeader
        back={{ href: '#verification', label: 'Verification queue' }}
        title={p.displayName}
        sub={`${providerTypeLabel(p.type)} application · submitted ${fmtDate(p.submittedAt)} · ${p.region} · ${p.languages.join(', ')}`}
        right={<><StatusPill status={p.status} />{p.isDemo && <DemoTag />}</>}
      />
      <div className="cols">
        <Card title="Documents" className="grow">
          <p className="muted small">Private storage. Each view is written to the audit log. In demo mode no file is stored.</p>
          <div className="docs">
            {p.documents.map((d) => {
              const exp = d.expiresOn !== undefined && d.expiresOn < todayIso();
              return (
                <div className={`doc ${exp ? 'doc-bad' : ''}`} key={d.kind}>
                  <div className="doc-preview"><Icon name="shield" size={28} /></div>
                  <strong>{docLabel(d.kind)}</strong>
                  {d.number && <span className="small">No. {d.number}</span>}
                  <span className="muted small">Uploaded {fmtDate(d.uploadedAt)}</span>
                  {d.expiresOn && <span className={`small ${exp ? 'bad strong' : ''}`}>{exp ? 'Expired' : 'Expires'} {fmtDate(d.expiresOn)}</span>}
                  <button className="btn btn-ghost btn-sm" onClick={() => run(() => api.viewDocument(p.id, d.kind), 'Document view logged')}>View document</button>
                </div>
              );
            })}
          </div>
        </Card>
        <Card title="Decision" className="side" right={<span className="muted small">{done}/{VERIFICATION_CHECKLIST.length} checked</span>}>
          <div className="progress"><span style={{ width: `${(done / VERIFICATION_CHECKLIST.length) * 100}%` }} /></div>
          {VERIFICATION_CHECKLIST.map((label, i) => (
            <label className={`check ${checks[i] ? 'check-on' : ''}`} key={label}>
              <input type="checkbox" checked={checks[i]} disabled={!open} onChange={(e) => setChecks((c) => c.map((v, j) => (j === i ? e.target.checked : v)))} />
              {label}
            </label>
          ))}
          {expired && <p className="alert alert-bad small">A document is expired. Approval is blocked — request changes.</p>}
          <textarea placeholder="Reason (required for changes or rejection — sent to the applicant)" value={reason} onChange={(e) => setReason(e.target.value)} disabled={!open} />
          <div className="row">
            <button className="btn btn-primary" disabled={!open || expired || done < VERIFICATION_CHECKLIST.length} onClick={() => act('approve')}><Icon name="check" size={16} /> Approve</button>
            <button className="btn btn-secondary" disabled={!open || !reason.trim()} onClick={() => act('request_changes')}>Request changes</button>
            <button className="btn btn-danger" disabled={!open || !reason.trim()} onClick={() => act('reject')}>Reject</button>
          </div>
          {!open && <p className="alert small">Decision recorded: <strong>{p.status.replace(/_/g, ' ')}</strong>{p.approvedAt ? ` on ${fmtDate(p.approvedAt)} by ${p.approvedBy}` : ''}{p.lastDecisionReason ? ` — “${p.lastDecisionReason}”` : ''}.</p>}
        </Card>
      </div>
      <Card title="Verification history">
        {history.length === 0 ? <Empty text="Submitted — no admin action yet." /> : (
          <ul className="timeline">
            {history.map((h) => <li key={h.id}><span className="muted small">{h.at.replace('T', ' ')}</span><span><strong>{h.action}</strong> by {h.actor}{h.details ? ` — ${h.details}` : ''}</span></li>)}
          </ul>
        )}
      </Card>
    </>
  );
}
