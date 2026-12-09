// DEMO data only. No real people, businesses, licences, prices or bookings.
// Every record has isDemo: true and the UI shows a DEMO label.

import type { Admin, AuditEntry, Booking, CommissionRule, Listing, Provider } from './types';

const day = (offset: number) => {
  const d = new Date();
  d.setDate(d.getDate() + offset);
  return d.toISOString().slice(0, 10);
};

export const demoProviders: Provider[] = [
  {
    id: 'prv-a', displayName: 'Applicant A (sample)', type: 'licensed_guide', region: 'Petra & Wadi Musa',
    languages: ['Arabic', 'English'], specialties: ['History', 'Hiking'], status: 'pending', submittedAt: day(-1),
    documents: [
      { kind: 'identity', storageRef: 'private/prv-a/id', uploadedAt: day(-1) },
      { kind: 'mota_guide_licence', storageRef: 'private/prv-a/licence', number: 'SAMPLE-0001', expiresOn: day(300), uploadedAt: day(-1) },
    ],
    isDemo: true,
  },
  {
    id: 'prv-b', displayName: 'Host B (sample)', type: 'host', region: 'Madaba',
    languages: ['Arabic', 'English'], specialties: ['Cooking'], status: 'pending', submittedAt: day(-2),
    documents: [
      { kind: 'identity', storageRef: 'private/prv-b/id', uploadedAt: day(-2) },
      { kind: 'venue_licence', storageRef: 'private/prv-b/venue', number: 'SAMPLE-0002', expiresOn: day(120), uploadedAt: day(-2) },
    ],
    isDemo: true,
  },
  {
    id: 'prv-c', displayName: 'Camp C (sample)', type: 'business', region: 'Wadi Rum',
    languages: ['Arabic', 'English'], specialties: ['Desert'], status: 'pending', submittedAt: day(-3),
    documents: [
      { kind: 'commercial_registration', storageRef: 'private/prv-c/cr', number: 'SAMPLE-0003', uploadedAt: day(-3) },
      { kind: 'tourism_approval', storageRef: 'private/prv-c/tourism', number: 'SAMPLE-0004', expiresOn: day(-10), uploadedAt: day(-3) },
    ],
    isDemo: true,
  },
  {
    id: 'prv-d', displayName: 'Organizer D (sample)', type: 'licensed_guide', region: 'Amman',
    languages: ['Arabic', 'English', 'French'], specialties: ['Food', 'Culture'], status: 'approved', submittedAt: day(-30),
    approvedAt: day(-25), approvedBy: 'admin-01',
    documents: [
      { kind: 'identity', storageRef: 'private/prv-d/id', uploadedAt: day(-30) },
      { kind: 'mota_guide_licence', storageRef: 'private/prv-d/licence', number: 'SAMPLE-0005', expiresOn: day(200), uploadedAt: day(-30) },
    ],
    isDemo: true,
  },
];

export const demoListings: Listing[] = [
  { id: 'lst-1', providerId: 'prv-d', type: 'experience', title: 'Downtown Amman food walk (sample)', region: 'Amman', pricePerPersonJod: 25, minGroup: 2, maxGroup: 8, status: 'published', isDemo: true },
  { id: 'lst-2', providerId: 'prv-d', type: 'private_tour', title: 'Private tour: Jerash (sample)', region: 'Jerash', pricePerPersonJod: 40, minGroup: 1, maxGroup: 6, status: 'published', isDemo: true },
  { id: 'lst-3', providerId: 'prv-a', type: 'group_trip', title: 'Sunrise walk: the Siq & Little Petra (sample)', region: 'Petra', pricePerPersonJod: 35, minGroup: 4, maxGroup: 12, status: 'draft', isDemo: true },
];

export const demoBookings: Booking[] = [
  { id: 'bk-1', ref: 'JS-0001', listingId: 'lst-1', providerId: 'prv-d', touristLabel: 'Tourist 1', date: day(3), seats: 2, grossJod: 50, status: 'requested', disputeOpen: false, isDemo: true },
  { id: 'bk-2', ref: 'JS-0002', listingId: 'lst-2', providerId: 'prv-d', touristLabel: 'Tourist 2', date: day(5), seats: 3, grossJod: 120, status: 'confirmed', disputeOpen: false, isDemo: true },
  { id: 'bk-3', ref: 'JS-0003', listingId: 'lst-1', providerId: 'prv-d', touristLabel: 'Tourist 3', date: day(-4), seats: 2, grossJod: 50, status: 'completed', disputeOpen: true, isDemo: true },
  { id: 'bk-4', ref: 'JS-0004', listingId: 'lst-2', providerId: 'prv-d', touristLabel: 'Tourist 4', date: day(8), seats: 1, grossJod: 40, status: 'cancelled_by_tourist', disputeOpen: false, isDemo: true },
];

/** Placeholder rates — the real ones come from provider agreements. */
export const demoCommissionRules: CommissionRule[] = [
  { scope: 'default', rateBps: 1200 },
  { scope: 'category', key: 'experience', rateBps: 1000 },
];

export const demoAdmins: Admin[] = [
  { id: 'admin-01', name: 'Demo admin', role: 'owner' },
  { id: 'admin-02', name: 'Demo reviewer', role: 'reviewer' },
];

export const demoAudit: AuditEntry[] = [
  { id: 'a-1', at: `${day(-25)}T10:12:00`, actor: 'admin-01', action: 'provider.approve', target: 'provider/prv-d', details: 'Licensed guide · licence expiry recorded (sample)' },
];

import type { CancellationTier, Dispute, Feedback, PlaceRecord, Review } from './types';
import placesJson from './places.json';

export const demoReviews: Review[] = [
  { id: 'rv-1', bookingId: 'bk-3', providerId: 'prv-d', rating: 5, text: 'Sample review text written for the demo.', createdAt: day(-3), status: 'visible', reported: false, isDemo: true },
  { id: 'rv-2', bookingId: 'bk-3', providerId: 'prv-d', rating: 2, text: 'Sample review reported by the provider as off-topic (demo).', createdAt: day(-2), status: 'visible', reported: true, isDemo: true },
];

export const demoDisputes: Dispute[] = [
  { id: 'ds-1', bookingId: 'bk-3', openedBy: 'tourist', summary: 'Sample dispute: trip started late (demo).', openedAt: day(-2), status: 'open', isDemo: true },
];

export const demoFeedback: Feedback[] = [
  { id: 'fb-1', from: 'Tourist 1', area: 'Plan', text: 'Sample feedback: add hotels to the plan (demo).', createdAt: day(-1), status: 'new', isDemo: true },
  { id: 'fb-2', from: 'Organizer D', area: 'Bookings', text: 'Sample feedback: show tourist dietary notes earlier (demo).', createdAt: day(-5), status: 'new', isDemo: true },
];

/** Real catalogue records from the app (lib/features/food/data/restaurant_catalog.dart). */
export const placeRecords: PlaceRecord[] = (placesJson as { id: string; name: string; town: string; sources: { title: string; url: string }[] }[])
  .map((p) => ({ ...p, kind: 'restaurant' as const, checkedOn: '2026-12-01', needsRecheck: false }));

/** Same tiers the tourist app shows on a listing (placeholder until agreed with providers). */
export const demoCancellation: CancellationTier[] = [
  { label: 'More than 48 h before', refundPercent: 100 },
  { label: '24–48 h before', refundPercent: 50 },
  { label: 'Less than 24 h', refundPercent: 0 },
  { label: 'Organizer cancels / too few people', refundPercent: 100 },
];
