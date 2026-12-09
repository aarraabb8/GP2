import { useMemo, useState } from 'react';
import { api, DecisionError, hasExpiredDocument, useAdminState, type Decision } from '../data/api';
import { VERIFICATION_CHECKLIST } from '../data/types';
import { Card, DemoTag, docLabel, Empty, fmtDate, PageHeader, providerTypeLabel, StatusPill } from '../components/ui';

export function VerificationQueue({ open }: { open: (id: string) => void }) {
  const { providers } = useAdminState();
  const pending = providers.filter((p) => p.status === 'pending').sort((a, b) => a.submittedAt.localeCompare(b.submittedAt));
  return (
    <>
      <PageHeader title="Verification queue" sub="Oldest first. A provider is visible to tourists only after approval here." />
      <Card>
        {pending.length === 0 ? (
          <Empty text="No applications waiting." />
        ) : (
          <table>
            <thead>
              <tr><th>Applicant</th><th>Category</th><th>Region</th><th>Submitted</th><th>Documents</th><th /></tr>
            </thead>
            <tbody>
              {pending.map((p) => (
                <tr key={p.id}>
                  <td>{p.displayName} {p.isDemo && <DemoTag />}</td>
                  <td>{providerTypeLabel(p.type)}</td>
                  <td>{p.region}</td>
                  <td>{fmtDate(p.submittedAt)}</td>
                  <td>
                    {p.documents.length}
                    {hasExpiredDocument(p) && <span className="pill pill-bad" style={{ marginLeft: 8 }}>expired</span>}
                  </td>
                  <td><button className="btn btn-secondary" onClick={() => open(p.id)}>Review</button></td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </Card>
    </>
  );
}

export function ApplicationReview({ id, back }: { id: string; back: () => void }) {
  const { providers, audit } = useAdminState();
  const p = providers.find((x) => x.id === id);
  const [checks, setChecks] = useState<boolean[]>(() => VERIFICATION_CHECKLIST.map(() => false));
  const [reason, setReason] = useState('');
  const [error, setError] = useState<string | null>(null);
  const history = useMemo(() => audit.filter((a) => a.target.startsWith(`provider/${id}`)), [audit, id]);
  if (!p) return <Empty text="Application not found." />;
  const expired = hasExpiredDocument(p);

  const act = (d: Decision) => {
    try {
      api.decide(p.id, d, { reason, checklist: checks });
      setError(null);
    } catch (e) {
      setError(e instanceof DecisionError ? e.message : 'Something went wrong');
    }
  };

  return (
    <>
      <button className="link" onClick={back}>← Verification queue</button>
      <PageHeader
        title={`${p.displayName} · ${providerTypeLabel(p.type)} application`}
        sub={`Submitted ${fmtDate(p.submittedAt)} · ${p.region} · ${p.languages.join(', ')}`}
        right={<StatusPill status={p.status} />}
      />
      <div className="cols">
        <Card title="Documents" className="grow">
          <p className="muted small">Private storage. Each view is written to the audit log. In demo mode no file is stored.</p>
          <div className="docs">
            {p.documents.map((d) => (
              <div className="doc" key={d.kind}>
                <strong>{docLabel(d.kind)}</strong>
                <span className="muted small">Uploaded {fmtDate(d.uploadedAt)}</span>
                {d.number && <span className="small">No. {d.number}</span>}
                {d.expiresOn && (
                  <span className={`small ${d.expiresOn < new Date().toISOString().slice(0, 10) ? 'bad' : ''}`}>Expires {fmtDate(d.expiresOn)}</span>
                )}
                <button className="btn btn-ghost" onClick={() => api.viewDocument(p.id, d.kind)}>View document</button>
              </div>
            ))}
          </div>
        </Card>
        <Card title="Checklist (all required)" className="side">
          {VERIFICATION_CHECKLIST.map((label, i) => (
            <label className="check" key={label}>
              <input
                type="checkbox"
                checked={checks[i]}
                disabled={p.status !== 'pending'}
                onChange={(e) => setChecks((c) => c.map((v, j) => (j === i ? e.target.checked : v)))}
              />
              {label}
            </label>
          ))}
          {expired && <p className="bad small">A document is expired. Approval is blocked — request changes.</p>}
          <textarea
            placeholder="Reason (required for changes or rejection — sent to the applicant)"
            value={reason}
            onChange={(e) => setReason(e.target.value)}
            disabled={p.status !== 'pending'}
          />
          {error && <p className="bad small">{error}</p>}
          <div className="row">
            <button className="btn btn-primary" disabled={p.status !== 'pending'} onClick={() => act('approve')}>Approve</button>
            <button className="btn btn-secondary" disabled={p.status !== 'pending'} onClick={() => act('request_changes')}>Request changes</button>
            <button className="btn btn-danger" disabled={p.status !== 'pending'} onClick={() => act('reject')}>Reject</button>
          </div>
          {p.status !== 'pending' && <p className="muted small">Decision recorded: {p.status.replace(/_/g, ' ')}{p.approvedAt ? ` on ${fmtDate(p.approvedAt)}` : ''}.</p>}
        </Card>
      </div>
      <Card title="Verification history">
        {history.length === 0 ? <Empty text="Submitted — no admin action yet." /> : (
          <ul className="history">
            {history.map((h) => <li key={h.id}><span className="muted">{h.at.replace('T', ' ')}</span> · {h.actor} · {h.action} · {h.details}</li>)}
          </ul>
        )}
      </Card>
    </>
  );
}
