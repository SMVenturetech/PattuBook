import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/ledger_models.dart';

class LedgerSnapshot {
  final ShopProfile shop;
  final List<Customer> customers;
  final List<LedgerEntry> entries;

  const LedgerSnapshot({
    required this.shop,
    required this.customers,
    required this.entries,
  });
}

class LocalLedgerStorage {
  static const _storeKey = 'pattubook_store_v2';
  static const _themeKey = 'pattubook_theme_mode';

  Future<String> getThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_themeKey) ?? 'system';
  }

  Future<void> setThemeMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode);
  }

  Future<LedgerSnapshot> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storeKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        return decodeJson(raw);
      } catch (_) {
        // Fallback to sample data if local JSON was malformed
      }
    }
    final seeded = createSampleSnapshot();
    await save(seeded);
    return seeded;
  }

  Future<void> save(LedgerSnapshot snapshot) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storeKey, encodeJson(snapshot));
  }

  String encodeJson(LedgerSnapshot snapshot) {
    return jsonEncode({
      'shop': snapshot.shop.toJson(),
      'customers': snapshot.customers.map((c) => c.toJson()).toList(),
      'entries': snapshot.entries.map((e) => e.toJson()).toList(),
    });
  }

  LedgerSnapshot decodeJson(String raw) {
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final shop = ShopProfile.fromJson(
      (decoded['shop'] as Map?)?.cast<String, dynamic>() ?? {},
    );
    final customers = ((decoded['customers'] as List?) ?? [])
        .whereType<Map>()
        .map((e) => Customer.fromJson(e.cast<String, dynamic>()))
        .toList();
    final entries = ((decoded['entries'] as List?) ?? [])
        .whereType<Map>()
        .map((e) => LedgerEntry.fromJson(e.cast<String, dynamic>()))
        .toList();
    return LedgerSnapshot(shop: shop, customers: customers, entries: entries);
  }

  static DateTime _daysAgo(int days, int hour, int min) {
    final now = DateTime.now();
    final base = DateTime(now.year, now.month, now.day, hour, min);
    return base.subtract(Duration(days: days));
  }

  static DateTime _monthsAgo(int monthsAgo, int day, int hour, int min) {
    final now = DateTime.now();
    return DateTime(now.year, now.month - monthsAgo, day, hour, min);
  }

  static LedgerSnapshot createSampleSnapshot() {
    const shop = ShopProfile(
      shopName: 'Sri Lakshmi Kirana & General Store',
      phone: '9845012345',
      upiId: 'lakshmistore@okaxis',
    );

    final customers = [
      Customer(
        id: 'c1',
        partyType: PartyType.customer,
        name: 'Ramesh Kumar',
        phone: '9845112233',
        note: 'Regular monthly khata • Near Temple St',
        dueType: DueScheduleType.monthlyDay,
        dueDay: 7,
        createdAt: _monthsAgo(4, 2, 10, 0),
      ),
      Customer(
        id: 'c2',
        partyType: PartyType.customer,
        name: 'Anita Textiles',
        phone: '9900223344',
        note: 'Bulk tea & snacks account',
        dueType: DueScheduleType.monthlyDay,
        dueDay: 5,
        createdAt: _monthsAgo(4, 10, 11, 0),
      ),
      Customer(
        id: 'c3',
        partyType: PartyType.customer,
        name: 'Suresh Auto Works',
        phone: '9740119988',
        note: 'Weekly settlement every Saturday',
        dueType: DueScheduleType.weeklyDay,
        dueDay: 6,
        createdAt: _daysAgo(25, 14, 0),
      ),
      Customer(
        id: 'c4',
        partyType: PartyType.customer,
        name: 'Meena Hostel',
        phone: '9611554433',
        note: 'Monthly grocery & rice bags',
        dueType: DueScheduleType.monthlyDay,
        dueDay: 10,
        createdAt: _monthsAgo(4, 5, 9, 30),
      ),
      Customer(
        id: 'c5',
        partyType: PartyType.customer,
        name: 'Karthik Rao',
        phone: '',
        note: 'Walk-in regular (no WhatsApp)',
        dueType: DueScheduleType.none,
        dueDay: 5,
        createdAt: _daysAgo(20, 18, 0),
      ),
      Customer(
        id: 'v1',
        partyType: PartyType.vendor,
        name: 'Annapurna Wholesale',
        phone: '9844001122',
        note: 'Rice, Atta & Dal supplier • APMC Yard',
        dueType: DueScheduleType.monthlyDay,
        dueDay: 5,
        createdAt: _monthsAgo(4, 1, 10, 0),
      ),
      Customer(
        id: 'v2',
        partyType: PartyType.vendor,
        name: 'Nandini Dairy Agency',
        phone: '9901122334',
        note: 'Daily morning milk & curd supply',
        dueType: DueScheduleType.weeklyDay,
        dueDay: 0,
        createdAt: _monthsAgo(2, 5, 8, 0),
      ),
      Customer(
        id: 'v3',
        partyType: PartyType.vendor,
        name: 'Sri Balaji Oil Mill',
        phone: '',
        note: 'Cooking oil tins • Settled weekly',
        dueType: DueScheduleType.none,
        dueDay: 5,
        createdAt: _daysAgo(30, 15, 0),
      ),
    ];

    final entries = [
      // Customer entries across 4 months ago (Aug), 1 month ago (Nov), and current week/month
      LedgerEntry(
        id: 'e_aug1',
        customerId: 'c1',
        type: LedgerEntryType.credit,
        amountPaise: 95000,
        itemDetails: 'Festival Dry Fruits & Ghee 1L',
        qtyNote: 'Bill #072',
        paymentMode: '',
        createdAt: _monthsAgo(4, 14, 16, 20),
      ),
      LedgerEntry(
        id: 'e_aug2',
        customerId: 'c1',
        type: LedgerEntryType.payment,
        amountPaise: 45000,
        itemDetails: 'Part cash paid in Aug',
        qtyNote: 'Cash',
        paymentMode: 'Cash',
        createdAt: _monthsAgo(4, 22, 19, 10),
      ),
      LedgerEntry(
        id: 'e_aug3',
        customerId: 'c2',
        type: LedgerEntryType.credit,
        amountPaise: 120000,
        itemDetails: 'Bulk Sugar 25kg & Tea Dust 3kg',
        qtyNote: 'Bill #081',
        paymentMode: '',
        createdAt: _monthsAgo(4, 19, 11, 45),
      ),
      LedgerEntry(
        id: 'e1',
        customerId: 'c1',
        type: LedgerEntryType.credit,
        amountPaise: 120000,
        itemDetails: 'Sona Masoori Rice 25kg',
        qtyNote: '1 bag • Bill #104',
        paymentMode: '',
        createdAt: _monthsAgo(1, 18, 17, 15),
      ),
      LedgerEntry(
        id: 'e2',
        customerId: 'c1',
        type: LedgerEntryType.payment,
        amountPaise: 70000,
        itemDetails: 'Part payment via UPI',
        qtyNote: 'GPay',
        paymentMode: 'UPI',
        createdAt: _monthsAgo(1, 24, 12, 40),
      ),
      LedgerEntry(
        id: 'e9',
        customerId: 'c4',
        type: LedgerEntryType.credit,
        amountPaise: 520000,
        itemDetails: 'Rice 50kg (2 bags), Refined Oil 15L Tin, Masala Pack',
        qtyNote: 'Monthly ration • Bill #112',
        paymentMode: '',
        createdAt: _monthsAgo(1, 12, 10, 30),
      ),
      LedgerEntry(
        id: 'e10',
        customerId: 'c4',
        type: LedgerEntryType.payment,
        amountPaise: 400000,
        itemDetails: 'NEFT / UPI monthly clearing',
        qtyNote: 'PhonePe',
        paymentMode: 'UPI',
        createdAt: _monthsAgo(1, 26, 15, 0),
      ),
      LedgerEntry(
        id: 'e3',
        customerId: 'c1',
        type: LedgerEntryType.credit,
        amountPaise: 86000,
        itemDetails: 'Ashirvaad Atta 10kg, Sunflower Oil 2L, Toor Dal 2kg',
        qtyNote: '4 items • Bill #218',
        paymentMode: '',
        createdAt: _daysAgo(4, 18, 20),
      ),
      LedgerEntry(
        id: 'e4',
        customerId: 'c1',
        type: LedgerEntryType.credit,
        amountPaise: 49000,
        itemDetails: 'Nandini Milk coupons, Curd & Bread',
        qtyNote: 'Morning delivery',
        paymentMode: '',
        createdAt: _daysAgo(1, 9, 10),
      ),
      LedgerEntry(
        id: 'e5',
        customerId: 'c2',
        type: LedgerEntryType.credit,
        amountPaise: 145000,
        itemDetails: 'Red Label Tea 2kg, Sugar 5kg, Biscuits',
        qtyNote: 'Staff pantry • Bill #192',
        paymentMode: '',
        createdAt: _daysAgo(3, 16, 45),
      ),
      LedgerEntry(
        id: 'e6',
        customerId: 'c2',
        type: LedgerEntryType.credit,
        amountPaise: 100000,
        itemDetails: 'Mineral Water Cans (20L x 15) & Paper Cups',
        qtyNote: '15 cans',
        paymentMode: '',
        createdAt: _daysAgo(1, 13, 15),
      ),
      LedgerEntry(
        id: 'e7',
        customerId: 'c3',
        type: LedgerEntryType.credit,
        amountPaise: 62000,
        itemDetails: 'Cool Drinks Crate & Tea Powder',
        qtyNote: '2 crates',
        paymentMode: '',
        createdAt: _daysAgo(3, 15, 0),
      ),
      LedgerEntry(
        id: 'e8',
        customerId: 'c3',
        type: LedgerEntryType.payment,
        amountPaise: 62000,
        itemDetails: 'Full weekly cash settlement',
        qtyNote: 'Receipt #55',
        paymentMode: 'Cash',
        createdAt: _daysAgo(1, 20, 5),
      ),
      LedgerEntry(
        id: 'e11',
        customerId: 'c4',
        type: LedgerEntryType.credit,
        amountPaise: 312000,
        itemDetails:
            'Idli Rava 10kg, Urad Dal 5kg, Groundnut Oil 5L, Onion 20kg',
        qtyNote: 'Kitchen stock • Bill #229',
        paymentMode: '',
        createdAt: _daysAgo(2, 11, 30),
      ),
      LedgerEntry(
        id: 'e12',
        customerId: 'c5',
        type: LedgerEntryType.payment,
        amountPaise: 100000,
        itemDetails: 'Monthly advance deposit',
        qtyNote: 'Cash',
        paymentMode: 'Cash',
        createdAt: _daysAgo(4, 19, 10),
      ),
      LedgerEntry(
        id: 'e13',
        customerId: 'c5',
        type: LedgerEntryType.credit,
        amountPaise: 65000,
        itemDetails: 'Ghee 500ml, Coffee Powder 250g, Cashews',
        qtyNote: '3 items',
        paymentMode: '',
        createdAt: _daysAgo(0, 10, 40),
      ),

      // Vendor entries
      LedgerEntry(
        id: 'ev1',
        customerId: 'v1',
        type: LedgerEntryType.credit,
        amountPaise: 1850000,
        itemDetails: 'Sona Masoori 25kg (10 bags), Toor Dal 50kg',
        qtyNote: 'Wholesale Inv #884',
        paymentMode: '',
        createdAt: _monthsAgo(1, 14, 10, 0),
      ),
      LedgerEntry(
        id: 'ev2',
        customerId: 'v1',
        type: LedgerEntryType.payment,
        amountPaise: 1200000,
        itemDetails: 'Bank transfer to Annapurna',
        qtyNote: 'RTGS/UPI',
        paymentMode: 'Bank',
        createdAt: _monthsAgo(1, 25, 16, 30),
      ),
      LedgerEntry(
        id: 'ev3',
        customerId: 'v1',
        type: LedgerEntryType.credit,
        amountPaise: 640000,
        itemDetails: 'Ashirvaad Atta 50kg & Sugar 100kg',
        qtyNote: 'Inv #912',
        paymentMode: '',
        createdAt: _daysAgo(3, 12, 15),
      ),
      LedgerEntry(
        id: 'ev4',
        customerId: 'v2',
        type: LedgerEntryType.credit,
        amountPaise: 245000,
        itemDetails: 'Weekly Milk & Curd Crates (7 days)',
        qtyNote: 'Morning route',
        paymentMode: '',
        createdAt: _daysAgo(2, 7, 15),
      ),
      LedgerEntry(
        id: 'ev5',
        customerId: 'v2',
        type: LedgerEntryType.payment,
        amountPaise: 150000,
        itemDetails: 'UPI paid to delivery agent',
        qtyNote: 'GPay',
        paymentMode: 'UPI',
        createdAt: _daysAgo(1, 8, 5),
      ),
      LedgerEntry(
        id: 'ev6',
        customerId: 'v3',
        type: LedgerEntryType.credit,
        amountPaise: 420000,
        itemDetails: 'Sunflower Oil 15L Tins x 2',
        qtyNote: '2 tins • Bill #41',
        paymentMode: '',
        createdAt: _daysAgo(4, 15, 45),
      ),
      LedgerEntry(
        id: 'ev7',
        customerId: 'v3',
        type: LedgerEntryType.payment,
        amountPaise: 420000,
        itemDetails: 'Settled in full by Cash',
        qtyNote: 'Receipt #41',
        paymentMode: 'Cash',
        createdAt: _daysAgo(2, 18, 20),
      ),
    ];

    return LedgerSnapshot(shop: shop, customers: customers, entries: entries);
  }
}
