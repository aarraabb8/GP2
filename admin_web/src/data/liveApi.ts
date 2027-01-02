// LiveAdminApi: the admin on the real JordanSide database (Khaled's Supabase).
// It reads what the app writes (guides, providers, sign-up requests, group
// trips, bookings, complaints, reviews, feedback, restaurants, app settings,
// the audit log) and maps it onto the page types in types.ts, so the pages
// stay as they are. Writes go only through what the server offers admins:
// review_group_trip, review_registration, set_account_status, resolve_complaint,
// flag_review + moderate_review, mark_feedback_reviewed, update_setting, and
// admin updates on guides and restaurants. Everything else answers plainly that
// the server does not support it yet. Nothing here invents a value.

import type { AdminApi, AdminState, AppSetting, Decision, ImpactTotal, ServicesData, VoucherCheck } from './api';
import { DecisionError, todayIso } from './api';
import type {
  Booking, BookingEvent, BookingStatus, CancellationTier, CommissionRule, Dispute, DisputeOutcome, Feedback, Listing,
  AuditEntry, ListingStatus, PlaceSuggestion, SuggestionStatus, Notice, PlaceRecord, PolicyVersion, Provider, ProviderStatus, Review,
} from './types';
import { getSession, insert, rpc, select, ServerError, signedUrl, signIn, signOut, update, type Session } from './supabase';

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
  // The booking row keeps its own status when the tourist cancels.
  if (cancellation && cancellation.status !== 'rejected') return 'cancelled_by_tourist';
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
    const loadAudit = async (): Promise<Row[]> => {
      try { return await rpc<Row[]>('search_audit_logs', { p_limit: 200 }); } catch (e) {
        errors.push(`Audit log (search_audit_logs): ${e instanceof Error ? e.message : String(e)}`);
        return [];
      }
    };
    const loadSent = async (): Promise<Row[]> => {
      try { return await rpc<Row[]>('search_audit_logs', { p_table: 'notifications', p_limit: 200 }); } catch (e) {
        errors.push(`Sent messages (search_audit_logs): ${e instanceof Error ? e.message : String(e)}`);
        return [];
      }
    };
    const [guides, users, trips, bookings, cancellations, complaints, reviews, feedback, restaurants, towns, settings, businesses, requests, auditRows, appSettings, sentRows, noteRows, suggestionRows] = await Promise.all([
      load('Guides', 'guides'),
      load('Users', 'users', 'select=id,first_name,last_name,email,role,created_at'),
      load('Group trips', 'group_trips', 'select=*&order=starts_at.desc'),
      load('Bookings', 'app_bookings', 'select=*&order=created_at.desc'),
      load('Cancellations', 'booking_cancellations'),
      load('Complaints', 'complaints', 'select=*&order=created_at.desc'),
      load('Reviews', 'reviews', 'select=*&order=created_at.desc'),
      load('App feedback', 'feedback', 'select=*&order=created_at.desc'),
      load('Restaurants', 'restaurants', 'select=id,name_en,town_id,sources,verified_on,is_active,needs_recheck&order=sort_order'),
      load('Towns', 'towns', 'select=id,name_en'),
      load('Booking settings', 'booking_settings'),
      load('Transport and food providers', 'service_providers'),
      load('Sign-up requests', 'registration_requests', 'select=*&order=submission_date.asc'),
      loadAudit(),
      load('App settings', 'app_settings', 'select=*&order=category,key'),
      loadSent(),
      load('Booking notes', 'booking_admin_notes', 'select=*&order=created_at.asc'),
      load('Suggested places', 'place_suggestions', 'select=*&order=created_at.desc'),
    ]);

    // Attendance and impact are newer than the rest: without them the pages say so.
    const optional = async <T,>(label: string, read: Promise<T>, none: T): Promise<T> => {
      try { return await read; } catch (e) {
        if (!(e instanceof ServerError && ['PGRST205', '42P01', 'PGRST202', '42883'].includes(e.code ?? ''))) errors.push(`${label}: ${e instanceof Error ? e.message : String(e)}`);
        return none;
      }
    };
    const [serviceRows, attendanceRows, impact] = await Promise.all([
      this.loadServices(errors),
      optional<Row[]>('Attendance (booking_attendance)', select('booking_attendance', 'select=booking_id,status,marked_at'), []),
      optional<ImpactTotal[] | 'missing'>('Local impact (impact_totals)', rpc<ImpactTotal[]>('impact_totals'), 'missing'),
    ]);
    const attendanceBy = new Map(attendanceRows.map((a) => [str(a.booking_id), a]));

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
      // submitted_documents holds storage paths: <user id>/<time>-<n>-<what it is>.<ext>
      const sub = requestBy.get(id)?.submitted_documents;
      for (const [i, path] of (Array.isArray(sub) ? sub : []).map(str).entries()) {
        const file = path.split('/').pop() ?? '';
        const kind = file.replace(/\.[a-z0-9]+$/i, '').replace(/^\d+-\d+-/, '').replace(/-/g, ' ') || `document ${i + 1}`;
        list.push({ kind: kind as Provider['documents'][number]['kind'], storageRef: path, uploadedAt: joined(id) });
      }
      return list;
    };
    const details = (id: string): Record<string, string> => {
      const d = requestBy.get(id)?.details;
      return d && typeof d === 'object' ? Object.fromEntries(Object.entries(d).map(([k, v]) => [k, str(v)])) : {};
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
        details: details(str(g.id)),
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
        details: details(str(b.id)),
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
        region: '', languages: [], specialties: [], status: 'pending', submittedAt: joined(id), documents: docs(id), details: details(id), isDemo: false,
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
          : undefined,
        hiddenByGuide: t.review_status === 'approved' && !t.published,
        rejected: t.review_status === 'rejected',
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
      if (b.responded_at) events.push({ at: str(b.responded_at).slice(0, 19), kind: b.status === 'declined' ? 'declined' : 'confirmed', by: 'provider', note: str(b.decline_reason) || undefined });
      const here = attendanceBy.get(str(b.id));
      if (here) events.push({ at: str(here.marked_at).slice(0, 19), kind: here.status === 'present' ? 'checked_in' : 'no_show', by: 'provider' });
      for (const n of noteRows) if (str(n.booking_id) === str(b.id)) events.push({ at: str(n.created_at).slice(0, 19), kind: 'note', by: 'admin', note: str(n.note) });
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
        attendance: here ? (here.status === 'present' ? 'present' : 'absent') : undefined,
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

    this.flagged = new Set(reviews.filter((r) => r.flagged === true).map((r) => str(r.id)));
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
      needsRecheck: r.needs_recheck === true,
    }));

    // Admins: only accounts with role admin. Other people in the audit log are kept apart as names.
    const admins: AdminState['admins'] = users.filter((u) => u.role === 'admin').map((u) => ({ id: str(u.id), name: person(str(u.id)), role: 'owner' as const }));
    const me = this.state.currentAdmin;
    if (me.id && !admins.some((x) => x.id === me.id)) admins.unshift(me);
    const actorNames: Record<string, string> = { system: 'System (server job)' };
    for (const a of auditRows) if (a.actor_id) actorNames[str(a.actor_id)] = str(a.actor_name) || person(str(a.actor_id));
    const suggestions: PlaceSuggestion[] = suggestionRows.map((s) => ({
      id: str(s.id), from: person(str(s.user_id)), name: str(s.place_name), area: str(s.area), description: str(s.description),
      story: str(s.story) || undefined, contactEmail: str(s.contact_email), photoCount: Number(s.photo_count ?? 0),
      status: str(s.status) as SuggestionStatus, reviewNote: str(s.review_note) || undefined, createdAt: day(s.created_at),
    }));

    // Audit log: written by the server trigger audit_row() on its tables. Guides and providers use
    // the provider/<id> target so their history shows on their page.
    const TARGET: Record<string, string> = { guides: 'provider', service_providers: 'provider' };
    const audit: AuditEntry[] = auditRows.map((a) => {
      const table = str(a.table_name);
      let record = str(a.record_id);
      if (table === 'registration_requests') record = str(a.new_values?.applicant_id ?? a.old_values?.applicant_id) || record;
      const target = `${TARGET[table] ?? (table === 'registration_requests' ? 'provider' : table)}/${record}`;
      const values: Row = a.new_values && typeof a.new_values === 'object' ? a.new_values : a.old_values ?? {};
      const details = Object.entries(values)
        .filter(([k]) => !['id', 'created_at', 'updated_at'].includes(k))
        .slice(0, 6)
        .map(([k, v]) => `${k}: ${typeof v === 'object' ? JSON.stringify(v) : str(v)}`)
        .join(' · ')
        .slice(0, 240);
      return {
        id: str(a.id),
        at: str(a.created_at).slice(0, 19),
        actor: str(a.actor_id) || 'system',
        action: `${table}.${str(a.action).toLowerCase()}`,
        target,
        details: table === 'registration_requests' ? `request ${short(str(a.record_id))} · ${details}` : details,
      };
    });

    const services: AdminState['services'] = serviceRows === 'missing' ? 'missing' : {
      ...serviceRows,
      names: Object.fromEntries([...users.map((u) => [str(u.id), person(str(u.id))]), ...businesses.map((b) => [str(b.id), str(b.business_name) || person(str(b.id))])]),
    };

    this.bookingUser = new Map(bookings.map((b) => [str(b.id), str(b.user_id)]));
    // Messages an admin sent (admin_send_notification saves type admin_message; the audit log keeps the text).
    const providerIds = new Set(providers.map((p) => p.id));
    const notices: Notice[] = sentRows
      .filter((a) => str(a.action).toUpperCase() === 'INSERT' && a.new_values?.type === 'admin_message')
      .map((a) => {
        const v: Row = a.new_values;
        const uid = str(v.user_id);
        return {
          id: str(a.id),
          at: str(a.created_at).slice(0, 19),
          toKind: providerIds.has(uid) ? 'provider' : 'tourist',
          toLabel: person(uid),
          subject: str(v.title),
          body: str(v.body),
          related: providerIds.has(uid) ? `provider/${uid}` : `user/${uid}`,
          status: 'sent',
        };
      });

    const settingsList: AppSetting[] = appSettings.map((x) => ({
      key: str(x.key), value: Number(x.value), category: str(x.category), description: str(x.description),
      min: x.min_value == null ? undefined : Number(x.min_value), max: x.max_value == null ? undefined : Number(x.max_value),
      isInteger: x.is_integer === true, updatedAt: str(x.updated_at),
    }));

    this.set({
      providers, listings, bookings: bookingList, reviews: reviewList, disputes, feedback: feedbackList, places,
      audit, admins, actorNames, suggestions, appSettings: settingsList, notices, services, impact,
      policies: [policyFrom(settings[0])], loadErrors: errors, loading: false, loadedAt: new Date().toISOString(),
    });
  }

  /** 'missing' when the server does not have these tables yet; that is not an error to show. */
  private async loadServices(errors: string[]): Promise<Omit<ServicesData, 'names'> | 'missing'> {
    // Orders and rides: the server keeps the address and phone of the traveller from admins, so the columns are named.
    const columns: Record<string, string> = {
      food_orders: 'id,number,cook_id,user_id,food_fils,delivery_fils,deliver_at,status,reason,created_at',
      experience_offers: 'id,request_id,provider_id,provider_role,body,included,starts_at,hours,price_fils,status,created_at',
      ride_requests: 'id,offer_id,provider_id,user_id,from_town,to_town,starts_at,people,price_fils,status,reason,created_at',
    };
    const tables: [keyof Omit<ServicesData, 'names'>, string, string][] = [
      ['groups', 'activity_groups', 'created_at.desc'], ['activities', 'activities', 'starts_at.desc'], ['joins', 'activity_joins', 'created_at.desc'],
      ['reports', 'service_reports', 'created_at.desc'], ['kitchens', 'cook_kitchens', 'created_at.desc'], ['dishes', 'cook_dishes', 'created_at.desc'],
      ['foodOrders', 'food_orders', 'created_at.desc'], ['rideOffers', 'ride_offers', 'created_at.desc'], ['rideRequests', 'ride_requests', 'created_at.desc'],
      ['rewards', 'rewards', 'created_at.desc'], ['vouchers', 'reward_vouchers', 'taken_at.desc'],
      ['experiences', 'experience_requests', 'created_at.desc'], ['offers', 'experience_offers', 'created_at.asc'],
    ];
    let missing = 0;
    const added = ['experience_requests', 'experience_offers'];
    const rows = await Promise.all(tables.map(async ([, table, order]) => {
      try { return await select(table, `select=${columns[table] ?? '*'}&order=${order}`); } catch (e) {
        if (e instanceof ServerError && (e.code === 'PGRST205' || e.code === '42P01')) {
          missing++;
          if (added.includes(table)) return undefined;
        }
        else errors.push(`${table}: ${e instanceof Error ? e.message : String(e)}`);
        return [] as Row[];
      }
    }));
    if (missing === tables.length) return 'missing';
    return Object.fromEntries(tables.map(([key], i) => [key, rows[i]])) as unknown as Omit<ServicesData, 'names'>;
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

  async callService(fn: string, args: Record<string, unknown>) {
    await this.after(rpc(fn, args));
  }

  async checkVoucher(code: string, use: boolean) {
    let answer: VoucherCheck;
    try { answer = await rpc<VoucherCheck>('check_voucher', { p_code: code.trim(), p_use: use }); } catch (e) {
      throw new DecisionError(e instanceof Error ? e.message : String(e));
    }
    if (answer.result === 'used_now') await this.refresh();
    return answer;
  }

  /** booking id → the tourist's user id, for messages about a booking. */
  private bookingUser = new Map<string, string>();

  /**
   * admin_send_notification saves an in-app notification (type admin_message) for one user.
   * The server checks is_admin(), title ≤ 120 and message ≤ 2000 characters.
   */
  async sendMessage(to: Pick<Notice, 'toKind' | 'toLabel' | 'related'>, subject: string, body: string) {
    const [kind, id] = to.related.split('/');
    const userId = kind === 'provider' || kind === 'user' ? id : kind === 'booking' ? this.bookingUser.get(id) : undefined;
    if (!userId) throw new DecisionError('This message has no single account to go to');
    if (!subject.trim()) throw new DecisionError('Write a title');
    if (subject.trim().length > 120) throw new DecisionError('The title can be up to 120 characters');
    if (!body.trim()) throw new DecisionError('Write the message');
    if (body.trim().length > 2000) throw new DecisionError('The message can be up to 2000 characters');
    await this.after(rpc('admin_send_notification', { p_user_id: userId, p_title: subject.trim(), p_body: body.trim() }));
  }

  /** Ids of reviews that have a review_flags row (reviews.flagged). */
  private flagged = new Set<string>();

  /**
   * moderate_review hides only a flagged review and restores only a hidden one. A review nobody
   * reported is first flagged by the admin (flag_review keeps the reason in review_flags), then hidden.
   * Hiding notifies the author (type review_removed); the reason is not sent to them.
   */
  async setReviewHidden(reviewId: string, hidden: boolean, reason?: string) {
    if (!hidden) { await this.after(rpc('moderate_review', { p_review_id: reviewId, p_action: 'restore' })); return; }
    if (!reason?.trim()) throw new DecisionError('A reason is required to hide a review');
    await this.after((async () => {
      if (!this.flagged.has(reviewId)) await rpc('flag_review', { p_review_id: reviewId, p_reason: reason.trim() });
      await rpc('moderate_review', { p_review_id: reviewId, p_action: 'hide' });
    })());
  }

  /** update_setting checks is_admin(), the min/max range and whole numbers, and is audited on the server. */
  async updateSetting(key: string, value: number) {
    if (!Number.isFinite(value)) throw new DecisionError('Enter a number');
    await this.after(rpc('update_setting', { p_key: key, p_value: value }));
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
    await this.after(update('restaurants', `id=eq.${encodeURIComponent(id)}`, { verified_on: todayIso(), needs_recheck: false }).then((rows) => {
      if (rows.length === 0) throw new DecisionError('The server did not change this place');
    }));
  }

  async flagPlaceRecheck(id: string) {
    await this.after(update('restaurants', `id=eq.${encodeURIComponent(id)}`, { needs_recheck: true }).then((rows) => {
      if (rows.length === 0) throw new DecisionError('The server did not change this place');
    }));
  }

  /** booking_admin_notes: only admins can read or add rows, and the server records who wrote each one. */
  async addBookingNote(bookingId: string, note: string) {
    if (!note.trim()) throw new DecisionError('Write the note first');
    await this.after(insert('booking_admin_notes', { booking_id: bookingId, note: note.trim() }));
  }

  /** Opens one uploaded document in a new tab through a link that stops working after a minute. */
  async viewDocument(_providerId: string, storageRef: string) {
    const tab = window.open('', '_blank');
    try {
      const url = await signedUrl('documents', storageRef);
      if (tab) tab.location.href = url;
      else window.location.assign(url);
    } catch (e) {
      tab?.close();
      throw new DecisionError(e instanceof Error ? e.message : String(e));
    }
  }

  /** The admin update policy on place_suggestions. The traveller sees the status and the note in the app. */
  async reviewSuggestion(id: string, status: SuggestionStatus, note?: string) {
    if ((status === 'rejected' || status === 'info_needed') && !note?.trim()) throw new DecisionError('Write a note for the traveller');
    await this.after(update('place_suggestions', `id=eq.${encodeURIComponent(id)}`, { status, review_note: note?.trim() || null }).then((rows) => {
      if (rows.length === 0) throw new DecisionError('The server did not change this suggestion');
    }));
  }

  /* ───────── not on the server yet ───────── */

  private unsupported(): never { throw new DecisionError(NOT_ON_SERVER); }
  switchAdmin(_adminId: string) { /* one signed-in admin; nothing to switch */ }
  setCommissionRate(_scope: CommissionRule['scope'], _key: string | undefined, _rateBps: number) { this.unsupported(); }
  publishPolicy(_tiers: CancellationTier[], _note: string) { this.unsupported(); }
  sendExpiryReminder(_providerId: string) { this.unsupported(); }
  // audit_logs is written only by the server's own trigger; app accounts cannot add rows, so a CSV export is not logged.
  logExport(_kind: string, _rows: number) { /* nothing to write to yet: ask Khaled for an admin log function */ }
}
