enum PartyType {
  customer,
  vendor;

  static PartyType fromString(String? raw) {
    return raw == 'vendor' ? PartyType.vendor : PartyType.customer;
  }
}

enum DueScheduleType {
  none,
  monthlyDay,
  weeklyDay;

  String get apiValue {
    switch (this) {
      case DueScheduleType.monthlyDay:
        return 'monthly_day';
      case DueScheduleType.weeklyDay:
        return 'weekly_day';
      case DueScheduleType.none:
        return 'none';
    }
  }

  static DueScheduleType fromString(String? raw) {
    if (raw == 'monthly_day') return DueScheduleType.monthlyDay;
    if (raw == 'weekly_day') return DueScheduleType.weeklyDay;
    return DueScheduleType.none;
  }
}

enum LedgerEntryType {
  credit,
  payment;

  String get apiValue => name;

  static LedgerEntryType fromString(String? raw) {
    return raw == 'payment' ? LedgerEntryType.payment : LedgerEntryType.credit;
  }
}

enum PeriodKind { weekly, monthly, allTime }

enum StatementMode { calendarMonth, dueCycle, fifoUnpaid }

class ShopProfile {
  final String shopName;
  final String phone;
  final String upiId;

  const ShopProfile({
    required this.shopName,
    required this.phone,
    required this.upiId,
  });

  factory ShopProfile.defaults() => const ShopProfile(
        shopName: 'My Kirana Store',
        phone: '',
        upiId: '',
      );

  factory ShopProfile.fromJson(Map<String, dynamic> json) {
    return ShopProfile(
      shopName: (json['shopName'] ?? 'My Kirana Store').toString(),
      phone: (json['phone'] ?? '').toString(),
      upiId: (json['upiId'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'shopName': shopName,
        'phone': phone,
        'upiId': upiId,
      };

  ShopProfile copyWith({
    String? shopName,
    String? phone,
    String? upiId,
  }) {
    return ShopProfile(
      shopName: shopName ?? this.shopName,
      phone: phone ?? this.phone,
      upiId: upiId ?? this.upiId,
    );
  }
}

class Customer {
  final String id;
  final PartyType partyType;
  final String name;
  final String phone;
  final String note;
  final DueScheduleType dueType;
  final int dueDay; // 1..28 for monthlyDay, 0..6 (Sun..Sat) for weeklyDay
  final DateTime createdAt;

  const Customer({
    required this.id,
    this.partyType = PartyType.customer,
    required this.name,
    required this.phone,
    required this.note,
    this.dueType = DueScheduleType.none,
    this.dueDay = 7,
    required this.createdAt,
  });

  bool get isVendor => partyType == PartyType.vendor;

  factory Customer.fromJson(Map<String, dynamic> json) {
    return Customer(
      id: json['id'].toString(),
      partyType: PartyType.fromString(json['partyType']?.toString()),
      name: (json['name'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      note: (json['note'] ?? '').toString(),
      dueType: DueScheduleType.fromString(json['dueType']?.toString()),
      dueDay: (json['dueDay'] as num?)?.toInt() ?? 7,
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'partyType': partyType.name,
        'name': name,
        'phone': phone,
        'note': note,
        'dueType': dueType.apiValue,
        'dueDay': dueDay,
        'createdAt': createdAt.toIso8601String(),
      };

  Customer copyWith({
    PartyType? partyType,
    String? name,
    String? phone,
    String? note,
    DueScheduleType? dueType,
    int? dueDay,
  }) {
    return Customer(
      id: id,
      partyType: partyType ?? this.partyType,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      note: note ?? this.note,
      dueType: dueType ?? this.dueType,
      dueDay: dueDay ?? this.dueDay,
      createdAt: createdAt,
    );
  }
}

class LedgerEntry {
  final String id;
  final String customerId;
  final LedgerEntryType type;
  final int amountPaise;
  final String itemDetails;
  final String qtyNote;
  final String paymentMode;
  final String billPhotoBase64;
  final DateTime createdAt;

  const LedgerEntry({
    required this.id,
    required this.customerId,
    required this.type,
    required this.amountPaise,
    required this.itemDetails,
    required this.qtyNote,
    required this.paymentMode,
    this.billPhotoBase64 = '',
    required this.createdAt,
  });

  bool get isCredit => type == LedgerEntryType.credit;

  factory LedgerEntry.fromJson(Map<String, dynamic> json) {
    return LedgerEntry(
      id: json['id'].toString(),
      customerId: json['customerId'].toString(),
      type: LedgerEntryType.fromString(json['type']?.toString()),
      amountPaise: (json['amountPaise'] as num?)?.toInt() ?? 0,
      itemDetails: (json['itemDetails'] ?? '').toString(),
      qtyNote: (json['qtyNote'] ?? '').toString(),
      paymentMode: (json['paymentMode'] ?? '').toString(),
      billPhotoBase64: (json['billPhotoBase64'] ?? '').toString(),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'customerId': customerId,
        'type': type.apiValue,
        'amountPaise': amountPaise,
        'itemDetails': itemDetails,
        'qtyNote': qtyNote,
        'paymentMode': paymentMode,
        'billPhotoBase64': billPhotoBase64,
        'createdAt': createdAt.toIso8601String(),
      };

  LedgerEntry copyWith({
    String? customerId,
    LedgerEntryType? type,
    int? amountPaise,
    String? itemDetails,
    String? qtyNote,
    String? paymentMode,
    String? billPhotoBase64,
    DateTime? createdAt,
  }) {
    return LedgerEntry(
      id: id,
      customerId: customerId ?? this.customerId,
      type: type ?? this.type,
      amountPaise: amountPaise ?? this.amountPaise,
      itemDetails: itemDetails ?? this.itemDetails,
      qtyNote: qtyNote ?? this.qtyNote,
      paymentMode: paymentMode ?? this.paymentMode,
      billPhotoBase64: billPhotoBase64 ?? this.billPhotoBase64,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class PeriodTotals {
  final int creditPaise;
  final int paidPaise;

  const PeriodTotals({
    required this.creditPaise,
    required this.paidPaise,
  });

  int get netPaise => creditPaise - paidPaise;
}

class CustomerSummary {
  final Customer customer;
  final List<LedgerEntry> entries;
  final int totalCreditPaise;
  final int totalPaidPaise;
  final PeriodTotals week;
  final PeriodTotals month;

  const CustomerSummary({
    required this.customer,
    required this.entries,
    required this.totalCreditPaise,
    required this.totalPaidPaise,
    required this.week,
    required this.month,
  });

  int get netPaise => totalCreditPaise - totalPaidPaise;
  LedgerEntry? get lastEntry => entries.isNotEmpty ? entries.first : null;
}

class ShopTotals {
  final int headlineReceivablePaise;
  final int headlinePayablePaise;
  final int allTimeReceivablePaise;
  final int allTimePayablePaise;
  final int allTimeCustAdvancePaise;
  final int allTimeVendAdvancePaise;
  final PeriodTotals customerPeriodTotals;
  final PeriodTotals vendorPeriodTotals;

  const ShopTotals({
    required this.headlineReceivablePaise,
    required this.headlinePayablePaise,
    required this.allTimeReceivablePaise,
    required this.allTimePayablePaise,
    required this.allTimeCustAdvancePaise,
    required this.allTimeVendAdvancePaise,
    required this.customerPeriodTotals,
    required this.vendorPeriodTotals,
  });
}

class FifoCreditAllocation {
  final LedgerEntry entry;
  final int clearedPaise;
  final int unpaidPaise;

  const FifoCreditAllocation({
    required this.entry,
    required this.clearedPaise,
    required this.unpaidPaise,
  });
}

class FifoResult {
  final List<FifoCreditAllocation> credits;
  final int excessAdvancePaise;

  const FifoResult({
    required this.credits,
    required this.excessAdvancePaise,
  });
}

class DueStatus {
  final bool isOverdue;
  final bool isDueToday;
  final DateTime dueDate;
  final String label;
  final int daysOverdue;

  const DueStatus({
    required this.isOverdue,
    required this.isDueToday,
    required this.dueDate,
    required this.label,
    required this.daysOverdue,
  });
}

class StatementData {
  final Customer party;
  final String periodLabel;
  final int openingPaise;
  final List<LedgerEntry> entries;
  final int creditTotalPaise;
  final int paidTotalPaise;
  final int closingPaise;
  final bool isFifoUnpaidView;

  const StatementData({
    required this.party,
    required this.periodLabel,
    required this.openingPaise,
    required this.entries,
    required this.creditTotalPaise,
    required this.paidTotalPaise,
    required this.closingPaise,
    this.isFifoUnpaidView = false,
  });
}

class ParsedSlipItem {
  final String name;
  final double amount;

  const ParsedSlipItem({required this.name, required this.amount});
}

class ParsedPaperSlip {
  final List<ParsedSlipItem> items;
  final double computedTotal;
  final double? writtenTotal;
  final double diff;

  const ParsedPaperSlip({
    required this.items,
    required this.computedTotal,
    this.writtenTotal,
    this.diff = 0,
  });
}
