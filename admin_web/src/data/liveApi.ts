// LiveAdminApi: the admin on the real JordanSide database (Khaled's Supabase).
// It reads what the app writes (guides, group trips, bookings, complaints,
// reviews, feedback, restaurants) and maps it onto the page types in types.ts,
// so the pages stay as they are. Writes go only through what the server
// already offers to admins: review_group_trip, resolve_complaint, and admin
// updates on guides and restaurants. Everything else answers plainly that the
// server does not support it yet. Nothing here invents a value: unknown
// fields stay empty.

import type { AdminApi, AdminState, Decision } from './api';
import { DecisionError, todayIso } from './api';
import type {
  Booking, BookingEvent, BookingStatus, CancellationTier, CommissionRule, Dispute, DisputeOutcome, Feedback, Listing,
  ListingStatus, Notice, PlaceRecord, PolicyVersion, Provider, ProviderStatus, Review,
} from './types';
import { getSession, rpc, select, ServerError, signIn, signOut, update, type Session } from './supabase';

type Row = Record<string, any>;

const NOT_ON_SERVER = 'The server does not support this yet. Ask Khaled to add it.';
const REFRESH_MS = 30_000;

const str = (v: unknown) => (typeof v === 'string' ? v : v == null ? '' : String(v));
const day = (v: unknown) => str(v).slice(0, 10);
const jod = (fils: unknown) => Math.round(Number(fils ?? 0)) / 1000;
const short = (id: string) => (id ? id.slice(0, 8) : '—');

function providerStatus(v: unknown): ProviderStatus {
  const s = str(v);
  return (['pending', 'approved', 'rejected', 'suspended', 'changes_requested'] as string[]).includes(s) ? (s as ProviderStatus) : 'pending';
}

function bookingStatus(b: Row, cancellation?: Row): BookingStatus {
  switch (b.status) {
    case 'confirmed': return 'confirmed';
    case 'completed': return 'completed';
    case 'declined': return 'declined';
    // A cancellation request row is written only by the tourist (request_booking_cancellation).
    case 'cancelled': return cancellation ? 'cancelled_by_tourist' : 'cancelled_by_provider';
    default: return 'requested'; // pending, awaiting_guide
  }
}

/** booking_settings.cancellation_tiers → the page's tiers (refund % = 100 − fee %). */
function policyFrom(settings: Row | undefined): PolicyVersion {
  const raw: Row[] = Array.isArray(settings?.cancellation_tiers) ? settings!.cancellation_tiers : [];
  const tiers: CancellationTier[] = [...raw]
    .sort((a, b) => Number(b.min_hours_before ?? 0) - Number(a.min_hours_before ?? 0))
    .map((x) => ({
      label: Number(x.min_hours_before ?? 0) > 0 ? `${x.min_hours_before}+ hours before` : 'Later',
      refundPercent: 100 - Number(x.fee_percent ?? 0),
    }));
  return { version: 1, effectiveFrom: day(settings?.updated_at), tiers, publishedBy: 'server', note: 'From booking_settings on the server' };
}

const empty = (): AdminState => ({
  providers: [], listings: [], bookings: [], reviews: [], disputes: [], feedback: [], places: [], audit: [],
  rules: [], policies: [policyFrom(undefined)], notices: [], admins: [], currentAdmin: { id: '', name: '', role: 'owner' },
  mode: 'live', auth: 'signed_out', loadErrors: [],
});

export class LiveAdminApi implements AdminApi {
  private state: AdminState = empty();
  private listeners = new Set<() => void>();
  private timer: number | undefined;

  constructor() {
    const s = getSession();
    if (s) void this.start(s);
  }

  getState = () => this.state;

  subscribe = (l: () => void) => {
    this.listeners.add(l);
    return () => this.listeners.delete(l);
  };

  private set(next: Partial<AdminState>) {
    this.state = { ...this.state, ...next };
    this.listeners.forEach((l) => l());
  }

  /* ───────── sign-in ───────── */

  async signIn(email: string, password: string) {
    this.set({ auth: 'checking', authError: undefined });
    try {
      await this.start(await signIn(email.trim(), password));
    } catch (e) {
      this.set({ auth: 'signed_out', authError: e instanceof Error ? e.message : String(e) });
    }
  }

  async signOut() {
    window.clearInterval(this.timer);
    await signOut();
    this.state = empty();
    this.listeners.forEach((l) => l());
  }

  private async start(s: Session) {
    this.set({ auth: 'checking', currentAdmin: { id: s.userId, name: s.email, role: 'owner' } });
    let isAdmin = false;
    try {
      isAdmin = (await rpc<boolean>('is_admin')) === true;
    } catch (e) {
      if (e instanceof ServerError && e.status === 401) { await this.signOut(); return; }
      this.set({ auth: 'signed_out', authError: e instanceof Error ? e.message : String(e) });
      return;
    }
    if (!isAdmin) {
      this.set({ auth: 'not_admin' });
      return;
    }
    const me = { id: s.userId, name: s.email, role: 'owner' as const };
    this.set({ auth: 'admin', currentAdmin: me, admins: [me] });
    await this.refresh();
    window.clearInterval(this.timer);
    this.timer = window.setInterval(() => { if (document.visibilityState === 'visible') void this.refresh(); }, REFRESH_MS);
  }

  /* ───────── reading ───────── */

  /** Reloads every list. A list the server refuses is reported by name and stays empty. */
  async refresh() {
    if (this.state.auth !== 'admin') return;
    this.set({ loading: true });
    const errors: string[] = [];
    const load = async (label: string, table: string, query = 'select=*'): Promise<Row[]> => {
      try { return await select(table, query); } catch (e) {
        errors.push(`${label} (${table}): ${e instanceof Error ? e.message : String(e)}`);
        return [];
      }
    };
    // Live database, 24 Dec 2026: guides, users, reviews, complaints, feedback, service_providers and
    // registration_requests all have an admin SELECT policy using is_admin(), so plain reads see every row.
    const [guides, users, trips, bookings, cancellations, complaints, reviews, feedback, restaurants, towns, settings, businesses, requests] = await Promise.all([
      load('Guides', 'guides'),
      load('Users', 'users', 'select=id,first_name,last_name,email,role,created_at'),
      load('Group trips', 'group_trips', 'select=*&order=starts_at.desc'),
      load('Bookings', 'app_bookings', 'select=*&order=created_at.desc'),
      load('Cancellations', 'booking_cancellations'),
      load('Complaints', 'complaints', 'select=*&order=created_at.desc'),
      load('Reviews', 'reviews', 'select=*&order=created_at.desc'),
      load('App feedback', 'feedback', 'select=*&order=created_at.desc'),
      load('Restaurants', 'restaurants', 'select=id,name_en,town_id,sources,verified_on,is_active&order=sort_order'),
      load('Towns', 'towns', 'select=id,name_en'),
      load('Booking settings', 'booking_settings'),
      load('Transport and food providers', 'service_providers'),
      load('Sign-up requests', 'registration_requests', 'select=*&order=submission_date.asc'),
    ]);

    const userById = new Map(users.map((u) => [str(u.id), u]));
    const tripById = new Map(trips.map((t) => [str(t.id), t]));
    const cancelById = new Map(cancellations.map((c) => [str(c.booking_id), c]));
    const townName = new Map(towns.map((t) => [str(t.id), str(t.name_en)]));
    const tripGuideName = new Map(trips.map((t) => [str(t.guide_id), str(t.guide_name)]));
    const person = (id: string) => {
      const u = userById.get(id);
      const n = u ? `${str(u.first_name)} ${str(u.last_name)}`.trim() : '';
      return n || tripGuideName.get(id) || (u?.email ? str(u.email) : '') || `${short(id)}…`;
    };

    // The newest sign-up request per applicant decides the queue; review_registration acts on it.
    const requestBy = new Map<string, Row>();
    for (const r of requests) requestBy.set(str(r.applicant_id), r);
    this.requestFor = new Map([...requestBy].filter(([, r]) => r.status === 'pending').map(([id, r]) => [id, str(r.id)]));
    const joined = (id: string) => day(requestBy.get(id)?.submission_date ?? userById.get(id)?.created_at);
    const docs = (id: string, licence?: unknown) => {
      const list: Provider['documents'] = [];
      if (licence) list.push({ kind: 'mota_guide_licence', number: str(licence), storageRef: '', uploadedAt: joined(id) });
      const sub = requestBy.get(id)?.submitted_documents;
      const entries: [string, unknown][] = Array.isArray(sub) ? sub.map((d, i) => [str((d as Row)?.kind ?? (d as Row)?.type ?? `document ${i + 1}`), d])
        : sub && typeof sub === 'object' ? Object.entries(sub as Row) : [];
      for (const [kind] of entries) list.push({ kind: kind as Provider['documents'][number]['kind'], storageRef: '', uploadedAt: joined(id) });
      return list;
    };
    const statusOf = (id: string, own: unknown): ProviderStatus => {
      const r = requestBy.get(id);
      if (r?.status === 'pending') return 'pending';
      if (r?.status === 'rejected' && str(own) !== 'approved') return 'rejected';
      return providerStatus(own);
    };
    const providers: Provider[] = [
      ...guides.map((g): Provider => ({
        id: str(g.id),
        displayName: person(str(g.id)),
        type: 'licensed_guide',
        region: Array.isArray(g.regions) ? g.regions.join(', ') : '',
        languages: Array.isArray(g.languages) ? g.languages : [],
        specialties: Array.isArray(g.specialities) ? g.specialities : [],
        status: statusOf(str(g.id), g.approval_status),
        submittedAt: joined(str(g.id)),
        documents: docs(str(g.id), g.licence_number),
        lastDecisionReason: str(requestBy.get(str(g.id))?.rejection_reason) || undefined,
        isDemo: g.is_sample === true,
      })),
      ...businesses.map((b): Provider => ({
        id: str(b.id),
        displayName: str(b.business_name) || person(str(b.id)),
        type: str(b.provider_type) === 'food' ? 'food' : 'transport',
        region: str(b.region),
        languages: [],
        specialties: b.tier ? [str(b.tier)] : [],
        status: statusOf(str(b.id), b.approval_status),
        submittedAt: joined(str(b.id)),
        documents: docs(str(b.id)),
        lastDecisionReason: str(requestBy.get(str(b.id))?.rejection_reason) || undefined,
        isDemo: false,
      })),
    ];
    // A request whose applicant has no guide or provider row yet still shows in the queue.
    const known = new Set(providers.map((p) => p.id));
    for (const [id, r] of requestBy) {
      if (known.has(id) || r.status !== 'pending') continue;
      const kind = str(r.applicant_type);
      providers.push({
        id, displayName: person(id), type: kind === 'guide' ? 'licensed_guide' : kind === 'food' ? 'food' : 'transport',
        region: '', languages: [], specialties: [], status: 'pending', submittedAt: joined(id), documents: docs(id), isDemo: false,
      });
    }

    const listings: Listing[] = trips.map((t) => {
      let status: ListingStatus = 'draft';
      if (t.review_status === 'approved' && t.published) status = 'published';
      else if (t.review_status === 'rejected' || (t.review_status === 'approved' && !t.published)) status = 'suspended';
      return {
        id: str(t.id),
        providerId: str(t.guide_id),
        type: 'group_trip',
        title: str(t.title_en),
        region: str(t.destination_en),
        pricePerPersonJod: jod(t.price_per_seat_fils),
        minGroup: 1,
        maxGroup: Number(t.capacity ?? 0),
        status,
        suspendedReason: t.review_status === 'rejected' ? str(t.review_note) || undefined
          : t.review_status === 'approved' && !t.published ? 'Hidden by the guide' : undefined,
        reviewNote: t.review_status === 'pending' ? 'Waiting for admin review' : undefined,
        startsAt: str(t.starts_at),
        isDemo: false,
      };
    });

    const disputeByBooking = new Set(complaints.filter((c) => c.status === 'open').map((c) => str(c.booking_id)));
    const bookingList: Booking[] = bookings.map((b) => {
      const c = cancelById.get(str(b.id));
      const trip = b.trip_id ? tripById.get(str(b.trip_id)) : undefined;
      const events: BookingEvent[] = [{ at: str(b.created_at).slice(0, 19), kind: 'requested', by: 'tourist' }];
      if (c) events.push({ at: str(c.requested_at).slice(0, 19), kind: 'cancelled', by: 'tourist', note: [c.reason, c.status].filter(Boolean).join(' · ') });
      return {
        id: str(b.id),
        ref: `JS-${short(str(b.id)).toUpperCase()}`,
        listingId: str(b.trip_id ?? '') || `private:${str(b.title_en)}`,
        providerId: str(b.guide_id ?? trip?.guide_id ?? b.guide_key ?? ''),
        touristLabel: person(str(b.user_id)),
        date: day(b.starts_at),
        seats: Number(b.participants ?? 0),
        grossJod: jod(b.amount_fils),
        status: bookingStatus(b, c),
        disputeOpen: disputeByBooking.has(str(b.id)),
        policyVersion: 1,
        events,
        isDemo: false,
        title: str(b.title_en),
        paymentStatus: str(b.payment_status),
      };
    });

    const disputes: Dispute[] = complaints.map((c) => ({
      id: str(c.id),
      bookingId: str(c.booking_id),
      openedBy: 'tourist',
      summary: `${str(c.target_type)}: ${str(c.description)}`,
      openedAt: day(c.created_at),
      status: c.status === 'open' ? 'open' : 'resolved',
      outcome: (['full_refund', 'partial_refund', 'no_refund'] as string[]).includes(str(c.resolution)) ? (c.resolution as DisputeOutcome) : undefined,
      resolutionNote: str(c.resolution_note) || undefined,
      resolvedAt: c.resolved_at ? str(c.resolved_at).slice(0, 19) : undefined,
      isDemo: false,
    }));

    const reviewList: Review[] = reviews.map((r) => {
      const rating = Number(r.guide_rating ?? r.destination_rating ?? r.transport_rating ?? r.food_rating ?? 0);
      const text = [r.guide_comment, r.destination_comment, r.transport_comment, r.food_comment].filter(Boolean).join(' · ');
      return {
        id: str(r.id),
        bookingId: str(r.booking_id),
        providerId: str(r.guide_id),
        rating: Math.max(0, Math.min(5, Math.round(rating))),
        text: text || '—',
        createdAt: day(r.created_at),
        status: r.status === 'visible' ? 'visible' : 'hidden',
        hiddenReason: r.status && r.status !== 'visible' ? str(r.status) : undefined,
        reported: r.flagged === true,
        isDemo: false,
      };
    });

    const feedbackList: Feedback[] = feedback.map((f) => ({
      id: str(f.id),
      from: person(str(f.user_id)),
      area: str(f.topic) || 'other',
      text: str(f.message),
      createdAt: day(f.created_at),
      status: f.is_reviewed === true ? 'done' : 'new',
      isDemo: false,
    }));

    const places: PlaceRecord[] = restaurants.map((r) => ({
      id: str(r.id),
      name: str(r.name_en),
      town: townName.get(str(r.town_id)) || str(r.town_id),
      kind: 'restaurant',
      sources: Array.isArray(r.sources) ? r.sources.map((s: Row) => ({ title: str(s.title), url: str(s.url) })) : [],
      checkedOn: day(r.verified_on),
      needsRecheck: false,
    }));

    this.set({
      providers, listings, bookings: bookingList, reviews: reviewList, disputes, feedback: feedbackList, places,
      policies: [policyFrom(settings[0])], loadErrors: errors, loading: false, loadedAt: new Date().toISOString(),
    });
  }

  /* ───────── actions the server supports ───────── */

  private async after(p: Promise<unknown>) {
    try { await p; } catch (e) {
      throw new DecisionError(e instanceof Error ? e.message : String(e));
    }
    await this.refresh();
  }

  async reviewListing(listingId: string, approve: boolean, note?: string) {
    if (!approve && !note?.trim()) throw new DecisionError('A reason is required to reject a trip');
    await this.after(rpc('review_group_trip', { p_trip_id: listingId, p_decision: approve ? 'approved' : 'rejected', p_note: note?.trim() || null }));
  }

  setListingSuspended(listingId: string, suspended: boolean, reason?: string) {
    // On the server an admin hides a trip by rejecting its review, and shows it again by approving it.
    return this.reviewListing(listingId, !suspended, reason);
  }

  /** applicant id → id of their pending registration_requests row. */
  private requestFor = new Map<string, string>();

  async decide(providerId: string, decision: Decision, opts: { reason?: string; checklist: boolean[] }) {
    if (decision === 'request_changes') throw new DecisionError(NOT_ON_SERVER);
    if (decision === 'approve' && opts.checklist.some((c) => !c)) throw new DecisionError('Complete every checklist item before approving');
    if (decision === 'reject' && !opts.reason?.trim()) throw new DecisionError('A reason is required — it is sent to the applicant');
    const requestId = this.requestFor.get(providerId);
    if (requestId) {
      // review_registration updates the request, the guides or service_providers row and, on approval, users.role.
      await this.after(rpc('review_registration', { request_id: requestId, approve: decision === 'approve', reason: opts.reason?.trim() || null }));
      return;
    }
    // A guide row without a sign-up request (made before the request flow): the admin update policy on guides.
    await this.after(update('guides', `id=eq.${encodeURIComponent(providerId)}`,
      decision === 'approve' ? { approval_status: 'approved', licence_verified: true } : { approval_status: 'rejected' }).then((rows) => {
      if (rows.length === 0) throw new DecisionError('The server did not change this guide (no permission or not found)');
    }));
  }

  async suspendProvider(providerId: string, reason: string) {
    if (!reason.trim()) throw new DecisionError('A reason is required to suspend a provider');
    await this.after(rpc('set_account_status', { p_user_id: providerId, p_status: 'suspended' }));
  }

  async restoreProvider(providerId: string) {
    await this.after(rpc('set_account_status', { p_user_id: providerId, p_status: 'approved' }));
  }

  /** moderate_review: "hide" works only on a flagged review; "restore" only on a hidden one. The server keeps no reason. */
  async setReviewHidden(reviewId: string, hidden: boolean) {
    await this.after(rpc('moderate_review', { p_review_id: reviewId, p_action: hidden ? 'hide' : 'restore' }));
  }

  async setFeedbackDone(id: string, done: boolean) {
    await this.after(rpc('mark_feedback_reviewed', { p_feedback_id: id, p_reviewed: done }));
  }

  async resolveDispute(disputeId: string, outcome: DisputeOutcome, note: string, refundPercent?: number) {
    if (outcome === 'no_action') throw new DecisionError('The server needs full refund, partial refund or no refund');
    if (outcome === 'partial_refund' && !(refundPercent && refundPercent >= 1 && refundPercent <= 99)) {
      throw new DecisionError('Enter a refund percent from 1 to 99');
    }
    await this.after(rpc('resolve_complaint', {
      p_complaint_id: disputeId, p_resolution: outcome,
      p_refund_percent: outcome === 'partial_refund' ? refundPercent : null, p_note: note.trim() || null,
    }));
  }

  async markPlaceChecked(id: string) {
    await this.after(update('restaurants', `id=eq.${encodeURIComponent(id)}`, { verified_on: todayIso() }).then((rows) => {
      if (rows.length === 0) throw new DecisionError('The server did not change this place');
    }));
  }

  /* ───────── not on the server yet ───────── */

  private unsupported(): never { throw new DecisionError(NOT_ON_SERVER); }
  switchAdmin(_adminId: string) { /* one signed-in admin; nothing to switch */ }
  viewDocument(_providerId: string, _kind: string) { this.unsupported(); }
  addBookingNote(_bookingId: string, _note: string) { this.unsupported(); }
  flagPlaceRecheck(_id: string) { this.unsupported(); }
  setCommissionRate(_scope: CommissionRule['scope'], _key: string | undefined, _rateBps: number) { this.unsupported(); }
  publishPolicy(_tiers: CancellationTier[], _note: string) { this.unsupported(); }
  sendExpiryReminder(_providerId: string) { this.unsupported(); }
  sendMessage(_to: Pick<Notice, 'toKind' | 'toLabel' | 'related'>, _subject: string, _body: string) { this.unsupported(); }
  logExport(_kind: string, _rows: number) { /* no audit table on the server */ }
}
