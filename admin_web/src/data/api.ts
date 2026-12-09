// The admin talks to the backend only through AdminApi. Today the only
// implementation is DemoAdminApi (in-memory, resets on reload). When Khaled's
// backend contract is agreed, add a RemoteAdminApi that calls it with the
// signed-in admin's token; role checks must happen on the server.

import { useSyncExternalStore } from 'react';
import { demoAdmins, demoAudit, demoBookings, demoCommissionRules, demoListings, demoProviders } from './demoData';
import type { Admin, AuditEntry, Booking, CommissionRule, Listing, Provider } from './types';
import { VERIFICATION_CHECKLIST } from './types';

export interface AdminState {
  providers: Provider[];
  listings: Listing[];
  bookings: Booking[];
  audit: AuditEntry[];
  rules: CommissionRule[];
  admins: Admin[];
  currentAdmin: Admin;
  mode: 'demo' | 'live';
}

export type Decision = 'approve' | 'request_changes' | 'reject';

export interface AdminApi {
  getState(): AdminState;
  subscribe(listener: () => void): () => void;
  viewDocument(providerId: string, kind: string): void;
  decide(providerId: string, decision: Decision, opts: { reason?: string; checklist: boolean[] }): void;
  setListingSuspended(listingId: string, suspended: boolean, reason?: string): void;
  suspendProvider(providerId: string, reason: string): void;
}

export class DecisionError extends Error {}

/** Commission owed on a booking under the matching rule (provider > category > default). */
export function commissionFor(b: Booking, listing: Listing | undefined, rules: CommissionRule[]): { rateBps: number; amountJod: number } | null {
  if (b.status !== 'completed' && b.status !== 'confirmed') return null;
  const byProvider = rules.find((r) => r.scope === 'provider' && r.key === b.providerId);
  const byCategory = listing ? rules.find((r) => r.scope === 'category' && r.key === listing.type) : undefined;
  const rule = byProvider ?? byCategory ?? rules.find((r) => r.scope === 'default');
  if (!rule) return null;
  return { rateBps: rule.rateBps, amountJod: Math.round((b.grossJod * rule.rateBps) / 10000 * 100) / 100 };
}

/** True when any licence or approval document has an expiry in the past. */
export function hasExpiredDocument(p: Provider, today = new Date().toISOString().slice(0, 10)): boolean {
  return p.documents.some((d) => d.expiresOn !== undefined && d.expiresOn < today);
}

class DemoAdminApi implements AdminApi {
  private state: AdminState = {
    providers: structuredClone(demoProviders),
    listings: structuredClone(demoListings),
    bookings: structuredClone(demoBookings),
    audit: structuredClone(demoAudit),
    rules: structuredClone(demoCommissionRules),
    admins: demoAdmins,
    currentAdmin: demoAdmins[0],
    mode: 'demo',
  };
  private listeners = new Set<() => void>();
  private seq = 1;

  getState = () => this.state;

  subscribe = (l: () => void) => {
    this.listeners.add(l);
    return () => this.listeners.delete(l);
  };

  private commit(next: Partial<AdminState>, audit?: Omit<AuditEntry, 'id' | 'at' | 'actor'>) {
    const entries = audit
      ? [{ id: `a-${Date.now()}-${this.seq++}`, at: new Date().toISOString().slice(0, 19), actor: this.state.currentAdmin.id, ...audit }, ...this.state.audit]
      : this.state.audit;
    this.state = { ...this.state, ...next, audit: entries };
    this.listeners.forEach((l) => l());
  }

  viewDocument(providerId: string, kind: string) {
    this.commit({}, { action: 'document.view', target: `provider/${providerId}/${kind}`, details: 'Viewed (demo: no file is stored)' });
  }

  decide(providerId: string, decision: Decision, opts: { reason?: string; checklist: boolean[] }) {
    const p = this.state.providers.find((x) => x.id === providerId);
    if (!p) throw new DecisionError('Provider not found');
    if (p.status !== 'pending') throw new DecisionError('Only pending applications can be decided');
    const reason = opts.reason?.trim();
    if (decision === 'approve') {
      if (opts.checklist.length !== VERIFICATION_CHECKLIST.length || opts.checklist.some((c) => !c)) {
        throw new DecisionError('Complete every checklist item before approving');
      }
      if (hasExpiredDocument(p)) throw new DecisionError('A document is expired — request changes instead');
    } else if (!reason) {
      throw new DecisionError('A reason is required — it is sent to the applicant');
    }
    const status = decision === 'approve' ? 'approved' : decision === 'reject' ? 'rejected' : 'changes_requested';
    const today = new Date().toISOString().slice(0, 10);
    const updated: Provider = {
      ...p,
      status,
      lastDecisionReason: reason,
      ...(decision === 'approve' ? { approvedAt: today, approvedBy: this.state.currentAdmin.id } : {}),
    };
    this.commit(
      { providers: this.state.providers.map((x) => (x.id === providerId ? updated : x)) },
      { action: `provider.${decision}`, target: `provider/${providerId}`, details: reason ?? 'Checklist complete' },
    );
  }

  setListingSuspended(listingId: string, suspended: boolean, reason?: string) {
    if (suspended && !reason?.trim()) throw new DecisionError('A reason is required to suspend a listing');
    this.commit(
      {
        listings: this.state.listings.map((l) =>
          l.id === listingId ? { ...l, status: suspended ? 'suspended' : 'published', suspendedReason: suspended ? reason : undefined } : l,
        ),
      },
      { action: suspended ? 'listing.suspend' : 'listing.restore', target: `listing/${listingId}`, details: reason ?? '' },
    );
  }

  suspendProvider(providerId: string, reason: string) {
    if (!reason.trim()) throw new DecisionError('A reason is required to suspend a provider');
    this.commit(
      {
        providers: this.state.providers.map((p) => (p.id === providerId ? { ...p, status: 'suspended', lastDecisionReason: reason } : p)),
        listings: this.state.listings.map((l) => (l.providerId === providerId && l.status === 'published' ? { ...l, status: 'suspended', suspendedReason: 'Provider suspended' } : l)),
      },
      { action: 'provider.suspend', target: `provider/${providerId}`, details: reason },
    );
  }
}

export const api: AdminApi = new DemoAdminApi();

export function useAdminState(): AdminState {
  return useSyncExternalStore(api.subscribe, api.getState);
}
