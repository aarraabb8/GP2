// Domain types for the JordanSide admin. They mirror the marketplace data
// model in docs/backend_integration_audit.md §4 so the demo API can later be
// swapped for the real backend without touching the pages.

export type ProviderType = 'licensed_guide' | 'business' | 'host';
export type ProviderStatus = 'draft' | 'pending' | 'changes_requested' | 'approved' | 'rejected' | 'suspended';

export type DocumentKind = 'identity' | 'mota_guide_licence' | 'commercial_registration' | 'tourism_approval' | 'venue_licence';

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
  isDemo: boolean;
}

export type BookingStatus = 'requested' | 'confirmed' | 'declined' | 'cancelled_by_tourist' | 'cancelled_by_provider' | 'completed';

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
  isDemo: boolean;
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

export interface Admin {
  id: string;
  name: string;
  role: 'owner' | 'reviewer' | 'support';
}

/** Required checklist before an approval can be saved. */
export const VERIFICATION_CHECKLIST = [
  'Name on ID matches the profile',
  'Photo matches the ID',
  'Licence number and name match the licence card',
  'Licence not expired · expiry recorded',
  'Category is right (guide vs business vs host)',
] as const;
