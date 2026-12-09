# JordanSide Admin (web)

A separate web app for JordanSide admins: React + TypeScript + Vite. It is not part of the Flutter app.

## Run

You need Node.js 20+.

```
cd admin_web
npm install
npm run dev        # http://localhost:5174
npm run build      # type-check + production build into dist/
```

## What works now (DEMO data)

- **Overview:** counts and recent activity. No revenue is shown.
- **Verification queue → application review:**
  - documents (each view is logged)
  - a 5-item checklist that must be complete before approving
  - approval is blocked when a document is expired
  - a reason is required for "request changes" and "reject"
  - verification history
- **Providers:** list; suspend with a reason. This also suspends their published listings.
- **Listings:** suspend with a reason, or restore.
- **Bookings:** status filters; commission computed from the rate rules (provider > category > default). Payments are not connected.
- **Audit log:** every admin action, searchable.
- **Admins & roles:** read-only.

## Data source

Pages use only `src/data/api.ts` (`AdminApi`). Today it is `DemoAdminApi`: in-memory, and it resets on reload. Data comes from `src/data/demoData.ts`, where every record is marked DEMO.

To connect the real backend, after Khaled's API contract is agreed:
1. Implement `RemoteAdminApi` with the same interface.
2. Sign in the admin, and send their token with each request.
3. **Enforce admin roles on the server.** Never ship a service-role key to the browser.
