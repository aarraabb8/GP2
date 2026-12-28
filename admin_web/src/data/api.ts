// The admin talks to the backend only through AdminApi. Today the only
// implementation is DemoAdminApi (in-memory, resets on reload). When Khaled's
// backend contract is agreed, add a RemoteAdminApi that calls it with the
// signed-in admin's token; role checks must happen on the server too —
// the checks here only mirror them so the UI behaves the same.

import { useSyncExternalStore } from 'react';
import {
  demoAdmins, demoAudit, demoBookings, demoCommissionRules, demoDisputes, demoFeedback,
  demoListings, demoPolicies, demoProviders, demoReviews, placeRecords,
} from './demoData';
import type {
  Admin, AuditEntry, Booking, CancellationTier, CommissionRule, Dispute, DisputeOutcome, Feedback, Listing,
  Notice, Permission, PlaceRecord, PlaceSuggestion, SuggestionStatus, PolicyVersion, Provider, Review, Role,
} from './types';
import { ROLE_PERMISSIONS, verificationChecklist } from './types';
import { LiveAdminApi } from './liveApi';

export interface AppSetting {
  key: string; value: number; category: string; description: string;
  min?: number; max?: number; isInteger: boolean; updatedAt: string;
}

/** Rows of the newer services, as the server has them, with people's names by id. */
export interface ServicesData {
  groups: Record<string, any>[]; activities: Record<string, any>[]; joins: Record<string, any>[]; reports: Record<string, any>[];
  kitchens: Record<string, any>[]; dishes: Record<string, any>[]; foodOrders: Record<string, any>[];
  rideOffers: Record<string, any>[]; rideRequests: Record<string, any>[];
  rewards: Record<string, any>[]; vouchers: Record<string, any>[];
  /** Not there while the server does not have experience requests. */
  experiences?: Record<string, any>[]; offers?: Record<string, any>[];
  names: Record<string, string>;
}

/** One line of impact_totals(). kind null: all kinds together. test: made with test accounts. */
export interface ImpactTotal { test: boolean; kind: 'trip' | 'food' | 'ride' | 'activity' | null; done: number; travellers: number; locals: number; amount_fils: number; exact: boolean }

/** Answer of check_voucher(). */
export interface VoucherCheck { result: 'ready' | 'used_now' | 'used' | 'ended' | 'unknown'; code?: string; title_en?: string; title_ar?: string; partner_en?: string; partner_ar?: string; until?: string; used_at?: string | null }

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
  policies: PolicyVersion[];
  notices: Notice[];
  admins: Admin[];
  /** Live only: names of everyone in the audit log who is not an admin. */
  actorNames?: Record<string, string>;
  /** Live only: places travellers suggested. */
  suggestions?: PlaceSuggestion[];
  currentAdmin: Admin;
  mode: 'demo' | 'live';
  /** Live mode only: where sign-in stands. */
  auth?: 'signed_out' | 'checking' | 'not_admin' | 'admin';
  authError?: string;
  /** Live mode only: lists the server refused to send, by name and reason. */
  loadErrors?: string[];
  loading?: boolean;
  loadedAt?: string;
  /** Live only: app_settings rows (key, value, category, range); changed through update_setting. */
  appSettings?: AppSetting[];
  /** Live only. What finished bookings were worth to local people; 'missing' until the migrations of 28 Dec 2026 are on the server. */
  impact?: ImpactTotal[] | 'missing';
  /** Live only. 'missing' until the four migrations of 27 Dec 2026 are on the server. */
  services?: ServicesData | 'missing';
}

export type Decision = 'approve' | 'request_changes' | 'reject';

/** Actions may finish later (live server) or at once (demo). */
type Act = void | Promise<void>;

export interface AdminApi {
  getState(): AdminState;
  subscribe(listener: () => void): () => void;
  /** Demo only: act as another sample admin to see what each role can do. */
  switchAdmin(adminId: string): void;
  viewDocument(providerId: string, kind: string): Act;
  decide(providerId: string, decision: Decision, opts: { reason?: string; checklist: boolean[] }): Act;
  setListingSuspended(listingId: string, suspended: boolean, reason?: string): Act;
  suspendProvider(providerId: string, reason: string): Act;
  restoreProvider(providerId: string): Act;
  setReviewHidden(reviewId: string, hidden: boolean, reason?: string): Act;
  resolveDispute(disputeId: string, outcome: DisputeOutcome, note: string, refundPercent?: number): Act;
  /** Approve or reject a trip a guide submitted for review. */
  reviewListing(listingId: string, approve: boolean, note?: string): Act;
  /** Live mode: reload everything from the server. */
  refresh?(): Promise<void>;
  updateSetting?(key: string, value: number): Promise<void>;
  signIn?(email: string, password: string): Promise<void>;
  signOut?(): Promise<void>;
  addBookingNote(bookingId: string, note: string): Act;
  setFeedbackDone(id: string, done: boolean): Act;
  markPlaceChecked(id: string): Act;
  flagPlaceRecheck(id: string): Act;
  /** Live mode: answer a traveller's place suggestion. */
  reviewSuggestion?(id: string, status: SuggestionStatus, note?: string): Promise<void>;
  /** Live only: an admin function of the newer services, then a reload. */
  callService?(fn: string, args: Record<string, unknown>): Promise<void>;
  /** Looks a reward code up; use: also marks it as used. */
  checkVoucher?(code: string, use: boolean): Promise<VoucherCheck>;
  setCommissionRate(scope: CommissionRule['scope'], key: string | undefined, rateBps: number): Act;
  publishPolicy(tiers: CancellationTier[], note: string): Act;
  sendExpiryReminder(providerId: string): Act;
  sendMessage(to: Pick<Notice, 'toKind' | 'toLabel' | 'related'>, subject: string, body: string): Act;
  logExport(kind: string, rows: number): void;
}

export class DecisionError extends Error {}

export const can = (role: Role, p: Permission) => ROLE_PERMISSIONS[role].includes(p);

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

export const addDaysIso = (n: number) => new Date(Date.now() + n * 864e5).toISOString().slice(0, 10);

/** True when any licence or approval document has an expiry in the past. */
export function hasExpiredDocument(p: Provider, today = todayIso()): boolean {
  return p.documents.some((d) => d.expiresOn !== undefined && d.expiresOn < today);
}

/** Earliest document expiry within `days`, for approved providers. */
export function expiringSoon(p: Provider, days = 30): string | undefined {
  if (p.status !== 'approved') return undefined;
  const limit = addDaysIso(days);
  return p.documents.map((d) => d.expiresOn).filter((e): e is string => !!e && e <= limit).sort()[0];
}

export const currentPolicy = (s: AdminState) => s.policies[s.policies.length - 1];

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
    policies: structuredClone(demoPolicies),
    notices: [],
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

  private now() {
    return `${todayIso()}T${new Date().toTimeString().slice(0, 8)}`;
  }

  private guard(p: Permission) {
    if (!can(this.state.currentAdmin.role, p)) throw new DecisionError('Your role cannot do this');
  }

  private notice(n: Omit<Notice, 'id' | 'at' | 'status'>): Notice {
    return { ...n, id: `n-${Date.now()}-${this.seq++}`, at: this.now(), status: 'queued' };
  }

  private providerName(id: string) {
    return this.state.providers.find((p) => p.id === id)?.displayName ?? id;
  }

  private commit(next: Partial<AdminState>, audit?: Omit<AuditEntry, 'id' | 'at' | 'actor'>, notices: Notice[] = []) {
    const entries = audit ? [{ id: `a-${Date.now()}-${this.seq++}`, at: this.now(), actor: this.state.currentAdmin.id, ...audit }, ...this.state.audit] : this.state.audit;
    this.state = { ...this.state, ...next, audit: entries, notices: [...notices, ...(next.notices ?? this.state.notices)] };
    this.listeners.forEach((l) => l());
  }

  switchAdmin(adminId: string) {
    const a = this.state.admins.find((x) => x.id === adminId);
    if (a) { this.state = { ...this.state, currentAdmin: a }; this.listeners.forEach((l) => l()); }
  }

  viewDocument(providerId: string, kind: string) {
    this.guard('verify');
    this.commit({}, { action: 'document.view', target: `provider/${providerId}/${kind}`, details: 'Viewed (demo: no file is stored)' });
  }

  decide(providerId: string, decision: Decision, opts: { reason?: string; checklist: boolean[] }) {
    this.guard('verify');
    const p = this.state.providers.find((x) => x.id === providerId);
    if (!p) throw new DecisionError('Provider not found');
    if (p.status !== 'pending') throw new DecisionError('Only pending applications can be decided');
    const reason = opts.reason?.trim();
    if (decision === 'approve') {
      if (opts.checklist.length !== verificationChecklist(p.type).length || opts.checklist.some((c) => !c)) {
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
    const subject = decision === 'approve' ? 'Your application is approved' : decision === 'reject' ? 'Your application was not approved' : 'Changes needed on your application';
    this.commit(
      { providers: this.state.providers.map((x) => (x.id === providerId ? updated : x)) },
      { action: `provider.${decision}`, target: `provider/${providerId}`, details: reason || 'Checklist complete' },
      [this.notice({ toKind: 'provider', toLabel: p.displayName, subject, body: reason || 'You now appear to tourists with the “Checked by JordanSide” badge.', related: `provider/${providerId}` })],
    );
  }

  setListingSuspended(listingId: string, suspended: boolean, reason?: string) {
    this.guard('moderate_listings');
    const r = suspended ? need(reason, 'A reason is required to suspend a listing') : '';
    const l = this.state.listings.find((x) => x.id === listingId);
    if (!l) throw new DecisionError('Listing not found');
    this.commit(
      { listings: this.state.listings.map((x) => (x.id === listingId ? { ...x, status: suspended ? 'suspended' : 'published', suspendedReason: suspended ? r : undefined } : x)) },
      { action: suspended ? 'listing.suspend' : 'listing.restore', target: `listing/${listingId}`, details: r },
      [this.notice({ toKind: 'provider', toLabel: this.providerName(l.providerId), subject: suspended ? `Listing suspended: ${l.title}` : `Listing restored: ${l.title}`, body: r || 'Tourists can see and book it again.', related: `listing/${listingId}` })],
    );
  }

  suspendProvider(providerId: string, reason: string) {
    this.guard('suspend_providers');
    const r = need(reason, 'A reason is required to suspend a provider');
    this.commit(
      {
        providers: this.state.providers.map((p) => (p.id === providerId ? { ...p, status: 'suspended', lastDecisionReason: r } : p)),
        listings: this.state.listings.map((l) => (l.providerId === providerId && l.status === 'published' ? { ...l, status: 'suspended', suspendedReason: 'Provider suspended' } : l)),
      },
      { action: 'provider.suspend', target: `provider/${providerId}`, details: r },
      [this.notice({ toKind: 'provider', toLabel: this.providerName(providerId), subject: 'Your account is suspended', body: r, related: `provider/${providerId}` })],
    );
  }

  restoreProvider(providerId: string) {
    this.guard('suspend_providers');
    this.commit(
      { providers: this.state.providers.map((p) => (p.id === providerId && p.status === 'suspended' ? { ...p, status: 'approved' } : p)) },
      { action: 'provider.restore', target: `provider/${providerId}`, details: 'Listings stay suspended until restored one by one' },
      [this.notice({ toKind: 'provider', toLabel: this.providerName(providerId), subject: 'Your account is active again', body: 'Your listings stay paused until each one is checked and restored.', related: `provider/${providerId}` })],
    );
  }

  setReviewHidden(reviewId: string, hidden: boolean, reason?: string) {
    this.guard('moderate_reviews');
    const r = hidden ? need(reason, 'A reason is required to hide a review') : '';
    const v = this.state.reviews.find((x) => x.id === reviewId);
    const b = v && this.state.bookings.find((x) => x.id === v.bookingId);
    this.commit(
      { reviews: this.state.reviews.map((x) => (x.id === reviewId ? { ...x, status: hidden ? 'hidden' : 'visible', hiddenReason: hidden ? r : undefined, reported: false } : x)) },
      { action: hidden ? 'review.hide' : 'review.restore', target: `review/${reviewId}`, details: r },
      hidden && b ? [this.notice({ toKind: 'tourist', toLabel: b.touristLabel, subject: 'Your review was hidden', body: r, related: `review/${reviewId}` })] : [],
    );
  }

  resolveDispute(disputeId: string, outcome: DisputeOutcome, note: string) {
    this.guard('resolve_disputes');
    const n = need(note, 'Write a resolution note — it is sent to both sides');
    const d = this.state.disputes.find((x) => x.id === disputeId);
    if (!d || d.status !== 'open') throw new DecisionError('Dispute is not open');
    const b = this.state.bookings.find((x) => x.id === d.bookingId);
    const subject = `Dispute on ${b?.ref ?? d.bookingId} resolved: ${outcome.replace(/_/g, ' ')}`;
    this.commit(
      {
        disputes: this.state.disputes.map((x) => (x.id === disputeId ? { ...x, status: 'resolved', outcome, resolutionNote: n, resolvedAt: this.now() } : x)),
        bookings: this.state.bookings.map((x) => (x.id === d.bookingId ? { ...x, disputeOpen: false } : x)),
      },
      { action: 'dispute.resolve', target: `booking/${d.bookingId}`, details: `${outcome.replace(/_/g, ' ')} · ${n}` },
      b ? [
        this.notice({ toKind: 'tourist', toLabel: b.touristLabel, subject, body: n, related: `booking/${b.id}` }),
        this.notice({ toKind: 'provider', toLabel: this.providerName(b.providerId), subject, body: n, related: `booking/${b.id}` }),
      ] : [],
    );
  }

  addBookingNote(bookingId: string, note: string) {
    this.guard('booking_notes');
    const n = need(note, 'Write the note first');
    this.commit(
      { bookings: this.state.bookings.map((b) => (b.id === bookingId ? { ...b, events: [...b.events, { at: this.now(), kind: 'note', by: 'admin', note: n }] } : b)) },
      { action: 'booking.note', target: `booking/${bookingId}`, details: n },
    );
  }

  setFeedbackDone(id: string, done: boolean) {
    this.guard('feedback');
    this.commit(
      { feedback: this.state.feedback.map((f) => (f.id === id ? { ...f, status: done ? 'done' : 'new' } : f)) },
      { action: done ? 'feedback.done' : 'feedback.reopen', target: `feedback/${id}`, details: '' },
    );
  }

  markPlaceChecked(id: string) {
    this.guard('places');
    this.commit(
      { places: this.state.places.map((p) => (p.id === id ? { ...p, checkedOn: todayIso(), needsRecheck: false } : p)) },
      { action: 'place.checked', target: `place/${id}`, details: 'Sources re-checked' },
    );
  }

  flagPlaceRecheck(id: string) {
    this.guard('places');
    this.commit(
      { places: this.state.places.map((p) => (p.id === id ? { ...p, needsRecheck: true } : p)) },
      { action: 'place.flag', target: `place/${id}`, details: 'Flagged for re-check' },
    );
  }

  setCommissionRate(scope: CommissionRule['scope'], key: string | undefined, rateBps: number) {
    this.guard('policy');
    if (!Number.isFinite(rateBps) || rateBps < 0 || rateBps > 3000) throw new DecisionError('Rate must be between 0% and 30%');
    const exists = this.state.rules.some((r) => r.scope === scope && r.key === key);
    const rules = exists
      ? this.state.rules.map((r) => (r.scope === scope && r.key === key ? { ...r, rateBps } : r))
      : [...this.state.rules, { scope, key, rateBps }];
    this.commit({ rules }, { action: 'commission.set', target: `commission/${scope}${key ? `/${key}` : ''}`, details: `${rateBps / 100}%` });
  }

  publishPolicy(tiers: CancellationTier[], note: string) {
    this.guard('policy');
    const n = need(note, 'Say what changed — providers see this note');
    if (tiers.length === 0) throw new DecisionError('Add at least one tier');
    for (const t of tiers) {
      if (!t.label.trim()) throw new DecisionError('Every tier needs a label');
      if (!Number.isInteger(t.refundPercent) || t.refundPercent < 0 || t.refundPercent > 100) throw new DecisionError('Refunds must be whole numbers from 0 to 100');
    }
    const prev = this.state.policies[this.state.policies.length - 1];
    if (JSON.stringify(prev.tiers) === JSON.stringify(tiers)) throw new DecisionError('Nothing changed from the current version');
    const version = prev.version + 1;
    const v: PolicyVersion = { version, effectiveFrom: todayIso(), tiers: tiers.map((t) => ({ label: t.label.trim(), refundPercent: t.refundPercent })), publishedBy: this.state.currentAdmin.id, note: n };
    this.commit(
      { policies: [...this.state.policies, v] },
      { action: 'policy.publish', target: `policy/v${version}`, details: n },
      [this.notice({ toKind: 'all_providers', toLabel: 'All approved providers', subject: `Cancellation policy v${version}`, body: `${n} Applies to new bookings only; existing bookings keep v${prev.version}.`, related: `policy/v${version}` })],
    );
  }

  sendExpiryReminder(providerId: string) {
    this.guard('notify');
    const p = this.state.providers.find((x) => x.id === providerId);
    const exp = p && expiringSoon(p, 60);
    if (!p || !exp) throw new DecisionError('No licence is close to expiry');
    this.commit({}, { action: 'notice.expiry_reminder', target: `provider/${providerId}`, details: `Expires ${exp}` }, [
      this.notice({ toKind: 'provider', toLabel: p.displayName, subject: 'Your licence expires soon', body: `A document on your profile expires on ${exp}. Upload the renewed one to keep your badge.`, related: `provider/${providerId}` }),
    ]);
  }

  sendMessage(to: Pick<Notice, 'toKind' | 'toLabel' | 'related'>, subject: string, body: string) {
    this.guard('notify');
    const s = need(subject, 'Write a subject');
    const b = need(body, 'Write the message');
    this.commit({}, { action: 'notice.message', target: to.related, details: s }, [this.notice({ ...to, subject: s, body: b })]);
  }

  reviewListing(listingId: string, approve: boolean, note?: string) {
    this.setListingSuspended(listingId, !approve, note);
  }

  logExport(kind: string, rows: number) {
    this.guard('export');
    this.commit({}, { action: 'export.csv', target: kind, details: `${rows} rows` });
  }
}

/**
 * The real server by default. The old in-browser sample data comes back only
 * with VITE_ADMIN_DEMO=true (owner, 24 Dec 2026: the admin is not a demo any more).
 */
export const api: AdminApi = import.meta.env.VITE_ADMIN_DEMO === 'true' ? new DemoAdminApi() : new LiveAdminApi();

export function useAdminState(): AdminState {
  return useSyncExternalStore(api.subscribe, api.getState);
}

/** True when the signed-in admin's role allows `p`. */
export function useCan(p: Permission): boolean {
  return can(useAdminState().currentAdmin.role, p);
}
