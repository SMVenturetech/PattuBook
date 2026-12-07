# PattuBook (`v1.0.0`)

Clean, ultra-simple, zero-bloat digital ledger for small merchants in India — offline-first, no loan pop-ups, no coin charges for reminders, no ads, and no intrusive SMS or location permissions.

> *A product of SMVENTURE.*

---

## Features

- **Customers & Vendors Separation:** Dedicated `Customers (Receivable)` and `Vendors (Payable)` pill switcher with side-by-side Receivable & Payable totals, **Weekly (`Sun–Sat`) / Monthly (`1–31`) / All Time** period labels, and `Balance Change` (`↑ Added` / `↓ Cleared`).
- **Due / Salary Day Alerts:** Optional per-party settlement schedule (`Next Month Day 1st–28th` or `Weekly Day`), `Due / Overdue` badges, and a live Notification Bell (`🔔`).
- **Historical Ledger Matrix (Dedicated Page):**
  - **1. Period Credits & Receivables / Bills & Payables:** `Week-wise (Sun–Sat)`, `Month-wise`, `Year-wise`, and `Day-wise` grouping with customer/vendor & unpaid filters.
  - **2. Customer / Vendor × Week / Month Matrix:** Newest-first columns with **FIFO Unpaid Allocation** (paying November’s bill on Dec 7th clears November as `✓ Paid`).
- **Customer & Vendor Ledgers:** Chronological timeline of Credit/Stock Bills and Payments, Purchase Info (items, qty/bill note, attached paper slip photo), Weekly/Monthly breakdown, and sticky bottom entry buttons.
- **Paper Slip Scanner & Voice Quick-Fill:** Attach a paper chit photo, parse `item amount` lines (`rice 100 / oil 100` → `₹200`), flag written-total differences, or quick-fill via English voice/text parsing.
- **1-Tap WhatsApp Reminders (₹0 cost):** Pre-filled message with customer balance & merchant UPI details via `wa.me` or system share sheet.
- **Invoices & Pay via UPI QR Code:** `Calendar Month`, `Due Cycle` (custom cut-off date), and `Unpaid (FIFO)` statement modes with embedded `upi://pay` QR (`qr_flutter`) and WhatsApp / PNG Image sharing.
- **Shop & UPI Settings:** Shop Name, Phone, Merchant UPI ID + Static Shop QR preview, Light/Dark/System theme toggle, and JSON backup export.
- **Optional Cloudflare D1 Cloud Backup (Freemium):**
  - **Offline Free (₹0 forever):** Works 100% locally on the phone with unlimited parties & entries and zero sign-in required.
  - **Cloud Free (Optional):** Email + OTP sign-in (via Cloudflare Workers + D1 + Resend) for multi-device backup up to `100` parties & `1,000` entries.
  - **Cloud Pro:** Unlimited cloud backup & multi-device sync (`users.plan = 'pro'` in D1).

---

## Project Structure

```text
PattuBook/
├── .github/workflows/
│   ├── build_apk.yml          # Runs flutter test & builds Android APK / AAB
│   └── deploy_backend.yml     # Creates/updates Cloudflare D1 DB & deploys Worker
├── cloudflare_backend/        # Cloudflare Worker (TypeScript) + D1 SQL schema
│   ├── schema.sql
│   ├── wrangler.toml
│   └── src/
├── flutter_app/               # Flutter Android app (Riverpod + SharedPreferences + Cloud Sync)
│   ├── pubspec.yaml
│   ├── android/
│   ├── lib/
│   └── test/
└── prototype/
    └── index.html             # Single-file 430px mobile web preview with offline QR
```

---

## Cloudflare D1 + Resend Setup (Optional Cloud Sync)

In **GitHub Repo → Settings → Secrets and variables → Actions**, add:
- `CLOUDFLARE_API_TOKEN` — Cloudflare API token with **Workers Scripts: Edit** & **D1: Edit** permissions
- `CLOUDFLARE_ACCOUNT_ID` — Your Cloudflare Account ID
- `JWT_SECRET` — Long random string (`>= 32` chars) for signing auth JWTs & OTP hashes
- `RESEND_API_KEY` — Resend API key for 6-digit signup / password-reset emails
- `RESEND_FROM` — Verified sender email (e.g., `PattuBook <noreply@mail.smventuretech.com>`)

Pushing changes under `cloudflare_backend/**` (or manually running **Actions → Deploy PattuBook Cloudflare Backend**) automatically creates `pattubook-db` if missing, applies `schema.sql`, syncs Worker secrets, and deploys `pattubook-api.<your-subdomain>.workers.dev`. You can paste your deployed Worker URL into **Settings → Cloud Backup & Plan → Cloudflare Worker URL** inside the app.

---

## Pushing to GitHub (`PattuBook`) & Building APK

```powershell
cd C:\Users\sanoj.m\Downloads\MobileApp\PattuBook
git init
git add .
git commit -m "Initial PattuBook MVP"
git branch -M main
git remote add origin https://github.com/<your-org-or-user>/PattuBook.git
git push -u origin main
```

- Pushing changes under `flutter_app/**` triggers `.github/workflows/build_apk.yml` to run `flutter test`, build `.apk` & `.aab`, and publish `PattuBook-latest.apk` under **GitHub → Releases (`latest-test`)**.
- **Browser preview:** Open [`prototype/index.html`](prototype/index.html) directly in Chrome/Edge.
