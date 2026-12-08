import 'package:flutter_test/flutter_test.dart';
import 'package:pattubook/l10n/app_strings.dart';
import 'package:pattubook/models/ledger_models.dart';
import 'package:pattubook/utils/ledger_utils.dart';

void main() {
  group('PattuBook ledger, FIFO, due schedule, and parsers', () {
    final now = DateTime(2026, 12, 10, 14, 0);
    final c1 = Customer(
      id: 'c1',
      partyType: PartyType.customer,
      name: 'Ramesh Kumar',
      phone: '9845112233',
      note: '',
      dueType: DueScheduleType.monthlyDay,
      dueDay: 7,
      createdAt: DateTime(2026, 10, 1),
    );
    final c2 = Customer(
      id: 'c2',
      partyType: PartyType.customer,
      name: 'Karthik Rao',
      phone: '',
      note: '',
      createdAt: DateTime(2026, 11, 1),
    );
    final v1 = Customer(
      id: 'v1',
      partyType: PartyType.vendor,
      name: 'Annapurna Wholesale',
      phone: '9844001122',
      note: '',
      dueType: DueScheduleType.monthlyDay,
      dueDay: 5,
      createdAt: DateTime(2026, 10, 1),
    );

    final entries = [
      // Nov 2026: Ramesh buys 1000, pays 1000 on Dec 7 (next month!)
      LedgerEntry(
        id: 'e1',
        customerId: 'c1',
        type: LedgerEntryType.credit,
        amountPaise: 100000,
        itemDetails: 'Rice 25kg',
        qtyNote: '1 bag',
        paymentMode: '',
        createdAt: DateTime(2026, 11, 15, 10, 0),
      ),
      LedgerEntry(
        id: 'e2',
        customerId: 'c1',
        type: LedgerEntryType.payment,
        amountPaise: 100000,
        itemDetails: 'Salary day UPI',
        qtyNote: '',
        paymentMode: 'UPI',
        createdAt: DateTime(2026, 12, 7, 17, 0),
      ),
      // Dec 2026: Ramesh buys 500
      LedgerEntry(
        id: 'e3',
        customerId: 'c1',
        type: LedgerEntryType.credit,
        amountPaise: 50000,
        itemDetails: 'Atta & Oil',
        qtyNote: '2 items',
        paymentMode: '',
        createdAt: DateTime(2026, 12, 8, 12, 0),
      ),
      // Karthik advance
      LedgerEntry(
        id: 'e4',
        customerId: 'c2',
        type: LedgerEntryType.payment,
        amountPaise: 30000,
        itemDetails: 'Advance',
        qtyNote: '',
        paymentMode: 'Cash',
        createdAt: DateTime(2026, 12, 9, 9, 0),
      ),
      // Vendor Annapurna Nov bill (unpaid -> overdue past Dec 5)
      LedgerEntry(
        id: 'ev1',
        customerId: 'v1',
        type: LedgerEntryType.credit,
        amountPaise: 200000,
        itemDetails: 'Dal 50kg',
        qtyNote: 'Inv #1',
        paymentMode: '',
        createdAt: DateTime(2026, 11, 20, 11, 0),
      ),
    ];

    test('computes customer summary and Sun-Sat week label', () {
      final sum = computeCustomerSummary(c1, entries, now: now);
      expect(sum.totalCreditPaise, 150000);
      expect(sum.totalPaidPaise, 100000);
      expect(sum.netPaise, 50000); // ₹500 receivable
      expect(weekCompactLabel(now: now), 'Sun 6–Sat 12');
      expect(monthCompactLabel(now: now), '1–31 Dec');
    });

    test('separates customer receivable and vendor payable in ShopTotals', () {
      final totals = computeShopTotals(
        [c1, c2, v1],
        entries,
        PeriodKind.allTime,
        now: now,
      );
      expect(totals.allTimeReceivablePaise, 50000);
      expect(totals.allTimeCustAdvancePaise, 30000);
      expect(totals.allTimePayablePaise, 200000);
    });

    test('FIFO clears Nov bill when paid on Dec 7', () {
      final pivot = buildPartyPivotMatrix(
        customers: [c1],
        entries: entries,
        partyType: PartyType.customer,
        colMode: 'month',
      );
      // Sorted newest -> oldest: ['2026-12', '2026-11']
      expect(pivot.columns, ['2026-12', '2026-11']);
      final row = pivot.rows.first;
      expect(row.cells['2026-11']!.fifoUnpaidPaise, 0); // Nov cleared!
      expect(row.cells['2026-12']!.fifoUnpaidPaise, 50000); // Dec ₹500 left
    });

    test('detects overdue status using FIFO oldest unpaid bill', () {
      final c1Sum = computeCustomerSummary(c1, entries, now: now);
      final c1Due = computeDueStatus(c1, c1Sum, entries, now: now);
      // Nov is paid, oldest unpaid is Dec 8 -> due Jan 7, not overdue
      expect(c1Due, isNotNull);
      expect(c1Due!.isOverdue, false);
      expect(c1Due.label, 'Due 7 Jan');

      final v1Sum = computeCustomerSummary(v1, entries, now: now);
      final v1Due = computeDueStatus(v1, v1Sum, entries, now: now);
      // Nov 20 bill due Dec 5, today Dec 10 -> overdue by 5 days
      expect(v1Due, isNotNull);
      expect(v1Due!.isOverdue, true);
      expect(v1Due.daysOverdue, 5);
    });

    test('parses paper slip items, sum, and difference', () {
      final ok = parsePaperSlipText('rice 100\noil 100');
      expect(ok.items.length, 2);
      expect(ok.computedTotal, 200);
      expect(ok.diff, 0);

      final mismatch = parsePaperSlipText('atta 320\nsugar 180\ndal 140\ntotal 650');
      expect(mismatch.computedTotal, 640);
      expect(mismatch.writtenTotal, 650);
      expect(mismatch.diff, 10);
    });

    test('parses English voice transcript into party, amount, and items', () {
      final parsed = parseVoiceTranscript('Ramesh 200 rice and oil', [c1, c2]);
      expect(parsed.customerId, 'c1');
      expect(parsed.amount, 200);
      expect(parsed.itemDetails, 'Ramesh rice and oil');
    });

    test('computes all 3 invoice statement modes and UPI URI', () {
      final fifoStmt = computeStatementData(
        party: c1,
        allEntries: entries,
        mode: StatementMode.fifoUnpaid,
        monthKey: '2026-12',
        cutoffDate: now,
      );
      expect(fifoStmt.entries.length, 1);
      expect(fifoStmt.closingPaise, 50000);

      final uri = buildUpiUri(
        upiId: 'lakshmistore@okaxis',
        shopName: 'Sri Lakshmi Store',
        amountPaise: 50000,
      );
      expect(uri,
          'upi://pay?pa=lakshmistore%40okaxis&pn=Sri%20Lakshmi%20Store&am=500.00&cu=INR');

      final mlMsg = buildReminderMessage(
        shop: const ShopProfile(
          shopName: 'Store One',
          phone: '9845012345',
          upiId: 'store@okaxis',
        ),
        customer: c1,
        pendingPaise: 50000,
        lang: AppLang.ml,
      );
      expect(mlMsg.contains('നമസ്കാരം Ramesh Kumar'), isTrue);
      expect(mlMsg.contains('₹500'), isTrue);

      final mlInvoice = buildInvoiceShareText(
        shop: const ShopProfile(
          shopName: 'Store One',
          phone: '9845012345',
          upiId: 'store@okaxis',
        ),
        invoice: fifoStmt,
        lang: AppLang.ml,
      );
      expect(mlInvoice.contains('ആകെ ബാക്കി'), isTrue);
    });
  });
}
