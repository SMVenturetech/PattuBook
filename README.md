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

---

## Project Structure

```text
PattuBook/
├── .github/workflows/
│   └── build_apk.yml          # Runs flutter test & builds Android APK / AAB
├── flutter_app/               # Flutter Android app (Riverpod + SharedPreferences)
│   ├── pubspec.yaml
│   ├── android/
│   ├── lib/
│   └── test/
└── prototype/
    └── index.html             # Single-file 430px mobile web preview with offline QR
```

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
