// Domain types for the JordanSide admin. They mirror the marketplace data
// model in docs/backend_integration_audit.md §4 so the demo API can later be
// swapped for the real backend without touching the pages.

export type ProviderType = 'licensed_guide' | 'business' | 'host' | 'transport' | 'food';
export type ProviderStatus = 'draft' | 'pending' | 'changes_requested' | 'approved' | 'rejected' | 'suspended';

export type DocumentKind = 'identity' | 'mota_guide_licence' | 'commercial_registration' | 'tourism_approval' | 'venue_licence';

export type SuggestionStatus = 'submitted' | 'under_review' | 'info_needed' | 'approved' | 'rejected';

/** A place a traveller suggested in the app (place_suggestions). */
export interface PlaceSuggestion {
  id: string;
  from: string;
  name: string;
  area: string;
  description: string;
  story?: string;
  contactEmail: string;
  photoCount: number;
  status: SuggestionStatus;
  reviewNote?: string;
  createdAt: string;
}

export interface ProviderDocument {
  kind: DocumentKind;
  /** Reference into private storage. Never a public URL. */
  storageRef: string;
  number?: string;
  expiresOn?: string; // ISO date
  uploadedAt: string;
}

export interface Provider {
  id: string;
  displayName: string;
  type: ProviderType;
  region: string;
  languages: string[];
  specialties: string[];
  status: ProviderStatus;
  submittedAt: string;
  documents: ProviderDocument[];
  /** Set when an admin approves. Drives the badge date in the app. */
  approvedAt?: string;
  approvedBy?: string;
  lastDecisionReason?: string;
  /** What the applicant typed at sign-up and has no column of its own. */
  details?: Record<string, string>;
  isDemo: boolean;
}

export type ListingType = 'group_trip' | 'private_tour' | 'experience';
export type ListingStatus = 'draft' | 'published' | 'suspended';

export interface Listing {
  id: string;
  providerId: string;
  type: ListingType;
  title: string;
  region: string;
  pricePerPersonJod: number;
  minGroup: number;
  maxGroup: number;
  status: ListingStatus;
  suspendedReason?: string;
  /** Live only: approved, but its guide turned it off for travellers. */
  hiddenByGuide?: boolean;
  /** Live only: an admin said no. */
  rejected?: boolean;
  /** Live only: why the listing is not public yet. */
  reviewNote?: string;
  /** Live only: when the trip starts (ISO). */
  startsAt?: string;
  isDemo: boolean;
}

export type BookingStatus = 'requested' | 'confirmed' | 'declined' | 'cancelled_by_tourist' | 'cancelled_by_provider' | 'completed';

/** One step in a booking's life, written by whoever caused it. */
export interface BookingEvent {
  at: string; // ISO date-time
  kind: 'requested' | 'confirmed' | 'declined' | 'cancelled' | 'completed' | 'note' | 'checked_in' | 'no_show';
  by: 'tourist' | 'provider' | 'admin' | 'system';
  note?: string;
}

export interface Booking {
  id: string;
  ref: string;
  listingId: string;
  providerId: string;
  touristLabel: string;
  date: string;
  seats: number;
  grossJod: number;
  status: BookingStatus;
  disputeOpen: boolean;
  /** Cancellation policy version the tourist agreed to. Never changes after booking. */
  policyVersion: number;
  events: BookingEvent[];
  isDemo: boolean;
  /** Live only: the booking's own title (private guide requests have no listing). */
  title?: string;
  /** Live only: what the guide recorded on the trip day. */
  attendance?: 'present' | 'absent';
  /** Live only: not_collected or paid, as the server records it. */
  paymentStatus?: string;
}

export interface CommissionRule {
  scope: 'default' | 'category' | 'provider';
  key?: string; // listing type or provider id
  rateBps: number;
}

export interface AuditEntry {
  id: string;
  at: string;
  actor: string;
  action: string;
  target: string;
  details: string;
}

export type Role = 'owner' | 'reviewer' | 'support';

export interface Admin {
  id: string;
  name: string;
  role: Role;
}

/** What each role may do. The backend must enforce the same table. */
export type Permission =
  | 'verify' | 'suspend_providers' | 'moderate_listings' | 'moderate_reviews' | 'resolve_disputes'
  | 'booking_notes' | 'feedback' | 'places' | 'policy' | 'notify' | 'export';

export const ROLE_PERMISSIONS: Record<Role, Permission[]> = {
  owner: ['verify', 'suspend_providers', 'moderate_listings', 'moderate_reviews', 'resolve_disputes', 'booking_notes', 'feedback', 'places', 'policy', 'notify', 'export'],
  reviewer: ['verify', 'moderate_listings', 'moderate_reviews', 'places', 'notify', 'export'],
  support: ['resolve_disputes', 'booking_notes', 'feedback', 'notify', 'export'],
};

/** Required checklist before an approval can be saved. */
export const VERIFICATION_CHECKLIST = [
  'Name on ID matches the profile',
  'Photo matches the ID',
  'Licence number and name match the licence card',
  'Licence not expired · expiry recorded',
  'Category is right (guide vs business vs host)',
] as const;

/** Food providers and home cooks have no licence card, so nobody has to tick one. */
export const verificationChecklist = (type: Provider['type']): readonly string[] =>
  type === 'food' ? VERIFICATION_CHECKLIST.filter((c) => !c.startsWith('Licence')) : VERIFICATION_CHECKLIST;

export interface Review {
  id: string;
  bookingId: string; // reviews exist only for completed bookings
  providerId: string;
  rating: number; // 1–5
  text: string;
  createdAt: string;
  status: 'visible' | 'hidden';
  hiddenReason?: string;
  reported: boolean;
  isDemo: boolean;
}

export type DisputeOutcome = 'full_refund' | 'partial_refund' | 'no_refund' | 'no_action';

export interface Dispute {
  id: string;
  bookingId: string;
  openedBy: 'tourist' | 'provider';
  summary: string;
  openedAt: string;
  status: 'open' | 'resolved';
  outcome?: DisputeOutcome;
  resolutionNote?: string;
  resolvedAt?: string;
  isDemo: boolean;
}

export interface Feedback {
  id: string;
  from: string;
  area: string;
  text: string;
  createdAt: string;
  status: 'new' | 'done';
  isDemo: boolean;
}

export interface PlaceRecord {
  id: string;
  name: string;
  town: string;
  kind: 'restaurant';
  sources: { title: string; url: string }[];
  checkedOn: string;
  needsRecheck: boolean;
}

export interface CancellationTier {
  label: string;
  refundPercent: number;
}

/** A published cancellation policy. Versions are never edited, only superseded. */
export interface PolicyVersion {
  version: number;
  effectiveFrom: string; // ISO date
  tiers: CancellationTier[];
  publishedBy: string;
  note: string;
}

/** A message waiting for the messaging service. Nothing is sent from the admin itself. */
export interface Notice {
  id: string;
  at: string;
  toKind: 'provider' | 'tourist' | 'all_providers';
  toLabel: string;
  subject: string;
  body: string;
  related: string; // e.g. provider/prv-a, booking/bk-3
  /** queued: demo outbox, nothing sent. sent: saved as an in-app notification on the server. */
  status: 'queued' | 'sent';
}
