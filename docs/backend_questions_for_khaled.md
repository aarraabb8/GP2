# Questions for Khaled (backend) — needed before any integration

Please answer, or share the repository / API docs. Each question says why it matters.

## Access
1. Where is the backend code (repository link), and can it be shared read-only with the project? *(Needed to audit it instead of guessing.)*
2. Is there a running staging URL? Production? *(The app must never be tested against production.)*

## Stack
3. Framework and language (e.g. Node/Express, NestJS, Django, Laravel, .NET, Spring)?
4. Database: the same Supabase Postgres as GP1, or a separate one? Which tables did you create?
5. Hosting and how it's deployed?

## Authentication and roles
6. Does your backend use **Supabase Auth tokens** or its own login? If its own, do you issue JWTs, and how long do they live? Refresh?
7. How are roles stored (tourist / guide / partner / admin)? Can one user hold two roles (e.g. a guide who is also a tourist)?
8. How does an admin account get created?

## Existing APIs
9. List of existing endpoints (or OpenAPI / Swagger file) with request/response examples and error format.
10. Which of these exist already: listings / trips, sessions & seats, bookings, private requests, cancellations, reviews, notifications, file uploads, admin approval?

## Bookings
11. How is overbooking prevented (transaction, lock, conditional update)?
12. Booking statuses you use, and who can change each one?
13. Cancellation / refund rules: stored per listing or global?

## Providers and verification
14. Where are licence/ID documents stored, and who can read them? (They must be private.)
15. Is there a verification history (who approved, when)?

## Payments
16. Is any payment provider planned or contracted (PayTabs, HyperPay, Amazon Payment Services, other)? Without one, we will use "request to book / pay on site" — agreed?

## Other
17. Notifications: push (FCM) or in-app only?
18. Any AI-related endpoint planned?
19. Rate limiting and logging in place?
20. What do you need from the Flutter / Admin side — the data model in `backend_integration_audit.md` §4: does it fit yours?
