// Requests travellers write ("what I want, my budget") and the offers local
// people send. The server never gives an admin the phone numbers or the place.

import { Fragment, useState } from 'react';
import { api, useAdminState } from '../data/api';
import { Card, Empty, fmtDate, fmtDateTime, Icon, PageHeader, StatusPill, useFeedback } from '../components/ui';
import { t } from '../i18n';
import { jod, town } from './Services';

const FILTERS = ['open', 'confirmed', 'ended', 'all'] as const;
type Filter = (typeof FILTERS)[number];

export function Experiences() {
  const { services, reports } = useServices();
  const { confirm, run } = useFeedback();
  const [filter, setFilter] = useState<Filter>('open');
  const [shown, setShown] = useState<string | null>(null);
  const header = <PageHeader title={t('Experience requests')} sub={t('Travellers write what they want and their budget. Guides, home cooks and groups send offers. Remove a request that breaks the rules; both sides are told why.')} />;
  if (services === undefined) return <>{header}<Card><Empty text={t('Not available with sample data.')} /></Card></>;
  if (services === 'missing' || !services.experiences || !services.offers) {
    return <>{header}<Card><Empty text={t('This part is not switched on for the server yet, so the app shows it as “Not active yet”.')} /></Card></>;
  }
  const { experiences, offers, groups } = services;
  const name = (id: string) => services.names[id] ?? `${id.slice(0, 8)}…`;
  const now = Date.now();
  // Offers can still be chosen after the closing time, so the status stays "open".
  const inFilter = (s: string, f: Filter) => f === 'all' || (f === 'ended' ? !['open', 'confirmed'].includes(s) : s === f);
  const rows = experiences.filter((r) => inFilter(r.status, filter));

  const remove = async (id: string) => {
    const reason = await confirm({
      title: t('Remove this request?'), body: t('It disappears for local people, and the traveller and everyone with an offer get the reason. This cannot be undone.'),
      confirmLabel: t('Remove request'), danger: true, needReason: true, reasonLabel: t('Reason (sent to both sides)'),
    });
    if (reason !== null) run(() => api.callService!('remove_experience_request', { p_request: id, p_reason: reason }), t('Request removed'));
  };

  return (
    <>
      {header}
      <div className="row filters">
        {FILTERS.map((f) => (
          <button key={f} className={`chip ${filter === f ? 'chip-on' : ''}`} onClick={() => setFilter(f)}>
            {t(`requests ${f}`)} ({experiences.filter((r) => inFilter(r.status, f)).length})
          </button>
        ))}
      </div>
      <Card>
        {rows.length === 0 ? <Empty text={t('No requests here.')} /> : (
          <table>
            <thead><tr><th>{t('Request')}</th><th>{t('Day')}</th><th>{t('People')}</th><th>{t('Budget')}</th><th>{t('Offers')}</th><th>{t('Status')}</th><th /></tr></thead>
            <tbody>{rows.map((r) => {
              const sent = offers.filter((o) => o.request_id === r.id && o.status !== 'withdrawn');
              const reported = reports.some((x) => x.kind === 'experience' && x.ref_id === r.id && x.status === 'open');
              return (
                <Fragment key={r.id}>
                  <tr>
                    <td>
                      <div style={{ whiteSpace: 'pre-line' }}><bdi>{r.body}</bdi></div>
                      <div className="muted small">{name(r.user_id)} · {town(r.town)} · {t(`asks ${r.audience}`)} · {fmtDateTime(r.created_at)}</div>
                      {r.note && <div className="muted small">{t(r.status === 'removed' ? 'Why it was removed' : 'Why it was cancelled')}: <bdi>{r.note}</bdi></div>}
                      {reported && <div className="small"><a href="#reports">{t('Has an open problem report')}</a></div>}
                    </td>
                    <td className="nowrap">{fmtDate(r.day)}{r.flexible && <div className="muted small">{t('2 days before or after is fine')}</div>}</td>
                    <td>{r.people}</td>
                    <td className="nowrap">{jod(r.budget_fils)}</td>
                    <td>{sent.length === 0 ? '0' : (
                      <button className="btn btn-ghost btn-sm" aria-expanded={shown === r.id} onClick={() => setShown(shown === r.id ? null : r.id)}>{sent.length} <Icon name="chevron" size={14} /></button>
                    )}</td>
                    <td>
                      <StatusPill status={r.status} />
                      {r.status === 'open' && <div className="muted small">{new Date(r.closes_at).getTime() > now ? <>{t('Offers until')} {fmtDateTime(r.closes_at)}</> : t('No more offers')}</div>}
                      {r.status === 'cancelled' && <div className="muted small">{t(r.cancelled_by === 'local' ? 'By the local person' : 'By the traveller')}</div>}
                    </td>
                    <td>{['open', 'confirmed'].includes(r.status) && <button className="btn btn-danger btn-sm" onClick={() => void remove(r.id)}>{t('Remove request')}</button>}</td>
                  </tr>
                  {shown === r.id && sent.map((o) => (
                    <tr key={o.id}>
                      <td>
                        <strong>{o.provider_role === 'group' ? groups.find((g) => g.owner_id === o.provider_id)?.name ?? name(o.provider_id) : name(o.provider_id)}</strong> <span className="muted small">{t(`role ${o.provider_role}`)}</span>
                        <div style={{ whiteSpace: 'pre-line' }}><bdi>{o.body}</bdi></div>
                        <div className="muted small">{t('Included')}: <bdi>{o.included}</bdi></div>
                      </td>
                      <td className="nowrap" colSpan={2}>{fmtDateTime(o.starts_at)}<div className="muted small">{t('Hours')}: {o.hours}</div></td>
                      <td className="nowrap">{jod(o.price_fils)}</td>
                      <td />
                      <td colSpan={2}><StatusPill status={`offer_${o.status}`} /></td>
                    </tr>
                  ))}
                </Fragment>
              );
            })}</tbody>
          </table>
        )}
      </Card>
      <p className="muted small">{t('Phone numbers and the meeting place are only for the two people. They are not sent to this dashboard, and they are deleted when the experience ends.')}</p>
    </>
  );
}

function useServices() {
  const { services } = useAdminState();
  return { services, reports: services && services !== 'missing' ? services.reports : [] };
}
