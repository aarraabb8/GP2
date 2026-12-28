// What the finished bookings were worth to local people, for the team, the jury and possible sponsors.
// Amounts are booking prices. JordanSide takes no payments, so nothing here is a confirmed payment.

import type { ReactNode } from 'react';
import { type ImpactTotal, useAdminState } from '../data/api';
import { Card, Empty, ExportButton, PageHeader } from '../components/ui';
import { t } from '../i18n';

const KINDS = ['trip', 'food', 'ride', 'activity'] as const;
const jod = (fils: number) => `JOD ${(Number(fils) / 1000).toLocaleString('en-GB', { maximumFractionDigits: 3 })}`;
const amount = (r: ImpactTotal) => (r.exact ? jod(r.amount_fils) : t('from {amount}', { amount: jod(r.amount_fils) }));

function Block({ title, rows, note }: { title: string; rows: ImpactTotal[]; note?: ReactNode }) {
  const all = rows.find((r) => r.kind === null);
  return (
    <Card title={title}>
      {note && <p className="muted small">{note}</p>}
      {!all || Number(all.done) === 0 ? <Empty text={t('No finished bookings yet.')} /> : (
        <>
          <div className="tiles">
            {[[t('Booked with local people'), amount(all)], [t('Local people and groups'), all.locals], [t('Travellers'), all.travellers], [t('Finished'), all.done]].map(([label, n]) => (
              <div className="tile" key={label}><span className="tile-n"><bdi>{n}</bdi></span><span className="tile-l">{label}</span></div>
            ))}
          </div>
          <table>
            <thead><tr><th>{t('Kind')}</th><th className="right">{t('Finished')}</th><th className="right">{t('Travellers')}</th><th className="right">{t('Local people and groups')}</th><th className="right">{t('Booking value')}</th></tr></thead>
            <tbody>{KINDS.map((k) => rows.find((r) => r.kind === k)).filter((r): r is ImpactTotal => !!r).map((r) => (
              <tr key={r.kind}><td>{t(`impact ${r.kind}`)}</td><td className="right">{r.done}</td><td className="right">{r.travellers}</td><td className="right">{r.locals}</td><td className="right nowrap"><bdi>{amount(r)}</bdi></td></tr>
            ))}</tbody>
          </table>
        </>
      )}
    </Card>
  );
}

export function Impact() {
  const { impact, mode } = useAdminState();
  const rows = Array.isArray(impact) ? impact : [];
  return (
    <>
      <PageHeader title={t('Local impact')} sub={t('What finished trips, meals, rides and activities were worth to local people. These are booking prices: people are paid directly, so JordanSide does not confirm payments.')}
        right={rows.length > 0 ? <ExportButton kind="impact" header={['accounts', 'kind', 'finished', 'travellers', 'locals', 'booking_value_jod', 'exact']}
          rows={() => rows.map((r) => [r.test ? 'test' : 'real', r.kind ?? 'all', r.done, r.travellers, r.locals, Number(r.amount_fils) / 1000, r.exact])} /> : undefined} />
      {mode === 'demo' ? <Card><Empty text={t('Only available when signed in to the server.')} /></Card>
        : impact === 'missing' ? <Card><Empty text={t('The server does not have this yet. It needs the migrations of 28 December 2026.')} /></Card>
          : (
            <>
              <Block title={t('Real accounts')} rows={rows.filter((r) => !r.test)} />
              <Block title={t('Test accounts')} rows={rows.filter((r) => r.test)} note={t('Made for testing. Never show these numbers as real results.')} />
            </>
          )}
    </>
  );
}
