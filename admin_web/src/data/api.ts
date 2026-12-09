// The admin talks to the backend only through AdminApi. Today the only
// implementation is DemoAdminApi (in-memory, resets on reload). When Khaled's
// backend contract is agreed, add a RemoteAdminApi that calls it with the
// signed-in admin's token; role checks must happen on the server.

import { useSyncExternalStore } from 'react';
import {
  demoAdmins, demoAudit, demoBookings, demoCancellation, demoCommissionRules, demoDisputes, demoFeedback,
  demoListings, demoProviders, demoReviews, placeRecords,
} from './demoData';
import type {
  Admin, AuditEntry, Booking, CancellationTier, CommissionRule, Dispute, DisputeOutcome, Feedback, Listing,
  PlaceRecord, Provider, Review,
} from './types';
import { VERIFICATION_CHECKLIST } from './types';

export interface AdminState {
  providers: Provider[];
  listings: Listing[];
  bookings: Booking[];
  reviews: Review[];
  disputes: Dispute[];
  feedback: Feedback[];
  places: PlaceRecord[];
  audit: AuditEntry[];
  rules: CommissionRule[];
  cancellation: CancellationTier[];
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
  restoreProvider(providerId: string): void;
  setReviewHidden(reviewId: string, hidden: boolean, reason?: string): void;
  resolveDispute(disputeId: string, outcome: DisputeOutcome, note: string): void;
  setFeedbackDone(id: string, done: boolean): void;
  markPlaceChecked(id: string): void;
  flagPlaceRecheck(id: string): void;
  setCommissionRate(scope: CommissionRule['scope'], key: string | undefined, rateBps: number): void;
}

export class DecisionError extends Error {}

/** Commission owed on a booking under the matching rule (provider > category > default). */
export function commissionFor(b: Booking, listing: Listing | undefined, rules: CommissionRule[]): { rateBps: number; amountJod: number } | null {
  if (b.status !== 'completed' && b.status !== 'confirmed') return null;
  const byProvider = rules.find((r) => r.scope === 'provider' && r.key === b.providerId);
  const byCategory = listing ? rules.find((r) => r.scope === 'category' && r.key === listing.type) : undefined;
  const rule = byProvider ?? byCategory ?? rules.find((r) => r.scope === 'default');
  if (!rule) return null;
  return { rateBps: rule.rateBps, amountJod: Math.round((b.grossJod * rule.rateBps) / 100) / 100 };
}

export const todayIso = () => {
  const d = new Date();
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
};

/** True when any licence or approval document has an expiry in the past. */
export function hasExpiredDocument(p: Provider, today = todayIso()): boolean {
  return p.documents.some((d) => d.expiresOn !== undefined && d.expiresOn < today);
}

const need = (v: string | undefined, msg: string) => {
  if (!v || !v.trim()) throw new DecisionError(msg);
  return v.trim();
};

class DemoAdminApi implements AdminApi {
  private state: AdminState = {
    providers: structuredClone(demoProviders),
    listings: structuredClone(demoListings),
    bookings: structuredClone(demoBookings),
    reviews: structuredClone(demoReviews),
    disputes: structuredClone(demoDisputes),
    feedback: structuredClone(demoFeedback),
    places: structuredClone(placeRecords),
    audit: structuredClone(demoAudit),
    rules: structuredClone(demoCommissionRules),
    cancellation: structuredClone(demoCancellation),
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
    const now = new Date();
    const at = `${todayIso()}T${now.toTimeString().slice(0, 8)}`;
    const entries = audit ? [{ id: `a-${now.getTime()}-${this.seq++}`, at, actor: this.state.currentAdmin.id, ...audit }, ...this.state.audit] : this.state.audit;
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
    } else {
      need(reason, 'A reason is required — it is sent to the applicant');
    }
    const status = decision === 'approve' ? 'approved' : decision === 'reject' ? 'rejected' : 'changes_requested';
    const updated: Provider = {
      ...p, status, lastDecisionReason: reason,
      ...(decision === 'approve' ? { approvedAt: todayIso(), approvedBy: this.state.currentAdmin.id } : {}),
    };
    this.commit(
      { providers: this.state.providers.map((x) => (x.id === providerId ? updated : x)) },
      { action: `provider.${decision}`, target: `provider/${providerId}`, details: reason || 'Checklist complete' },
    );
  }

  setListingSuspended(listingId: string, suspended: boolean, reason?: string) {
    const r = suspended ? need(reason, 'A reason is required to suspend a listing') : '';
    this.commit(
      { listings: this.state.listings.map((l) => (l.id === listingId ? { ...l, status: suspended ? 'suspended' : 'published', suspendedReason: suspended ? r : undefined } : l)) },
      { action: suspended ? 'listing.suspend' : 'listing.restore', target: `listing/${listingId}`, details: r },
    );
  }

  suspendProvider(providerId: string, reason: string) {
    const r = need(reason, 'A reason is required to suspend a provider');
    this.commit(
      {
        providers: this.state.providers.map((p) => (p.id === providerId ? { ...p, status: 'suspended', lastDecisionReason: r } : p)),
        listings: this.state.listings.map((l) => (l.providerId === providerId && l.status === 'published' ? { ...l, status: 'suspended', suspendedReason: 'Provider suspended' } : l)),
      },
      { action: 'provider.suspend', target: `provider/${providerId}`, details: r },
    );
  }

  restoreProvider(providerId: string) {
    this.commit(
      { providers: this.state.providers.map((p) => (p.id === providerId && p.status === 'suspended' ? { ...p, status: 'approved' } : p)) },
      { action: 'provider.restore', target: `provider/${providerId}`, details: 'Listings stay suspended until restored one by one' },
    );
  }

  setReviewHidden(reviewId: string, hidden: boolean, reason?: string) {
    const r = hidden ? need(reason, 'A reason is required to hide a review') : '';
    this.commit(
      { reviews: this.state.reviews.map((v) => (v.id === reviewId ? { ...v, status: hidden ? 'hidden' : 'visible', hiddenReason: hidden ? r : undefined, reported: false } : v)) },
      { action: hidden ? 'review.hide' : 'review.restore', target: `review/${reviewId}`, details: r },
    );
  }

  resolveDispute(disputeId: string, outcome: DisputeOutcome, note: string) {
    const n = need(note, 'Write a resolution note — it is sent to both sides');
    const d = this.state.disputes.find((x) => x.id === disputeId);
    if (!d || d.status !== 'open') throw new DecisionError('Dispute is not open');
    this.commit(
      {
        disputes: this.state.disputes.map((x) => (x.id === disputeId ? { ...x, status: 'resolved', outcome, resolutionNote: n } : x)),
        bookings: this.state.bookings.map((b) => (b.id === d.bookingId ? { ...b, disputeOpen: false } : b)),
      },
      { action: 'dispute.resolve', target: `dispute/${disputeId}`, details: `${outcome.replace(/_/g, ' ')} · ${n}` },
    );
  }

  setFeedbackDone(id: string, done: boolean) {
    this.commit(
      { feedback: this.state.feedback.map((f) => (f.id === id ? { ...f, status: done ? 'done' : 'new' } : f)) },
      { action: done ? 'feedback.done' : 'feedback.reopen', target: `feedback/${id}`, details: '' },
    );
  }

  markPlaceChecked(id: string) {
    this.commit(
      { places: this.state.places.map((p) => (p.id === id ? { ...p, checkedOn: todayIso(), needsRecheck: false } : p)) },
      { action: 'place.checked', target: `place/${id}`, details: 'Sources re-checked' },
    );
  }

  flagPlaceRecheck(id: string) {
    this.commit(
      { places: this.state.places.map((p) => (p.id === id ? { ...p, needsRecheck: true } : p)) },
      { action: 'place.flag', target: `place/${id}`, details: 'Flagged for re-check' },
    );
  }

  setCommissionRate(scope: CommissionRule['scope'], key: string | undefined, rateBps: number) {
    if (!Number.isFinite(rateBps) || rateBps < 0 || rateBps > 3000) throw new DecisionError('Rate must be between 0% and 30%');
    const exists = this.state.rules.some((r) => r.scope === scope && r.key === key);
    const rules = exists
      ? this.state.rules.map((r) => (r.scope === scope && r.key === key ? { ...r, rateBps } : r))
      : [...this.state.rules, { scope, key, rateBps }];
    this.commit({ rules }, { action: 'commission.set', target: `commission/${scope}${key ? `/${key}` : ''}`, details: `${rateBps / 100}%` });
  }
}

export const api: AdminApi = new DemoAdminApi();

export function useAdminState(): AdminState {
  return useSyncExternalStore(api.subscribe, api.getState);
}
