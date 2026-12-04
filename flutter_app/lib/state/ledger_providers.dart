import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/ledger_models.dart';
import '../services/local_ledger_storage.dart';

final localLedgerStorageProvider = Provider<LocalLedgerStorage>(
  (ref) => LocalLedgerStorage(),
);

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  final LocalLedgerStorage _storage;

  ThemeModeNotifier(this._storage) : super(ThemeMode.system) {
    _load();
  }

  Future<void> _load() async {
    final saved = await _storage.getThemeMode();
    if (saved == 'light') {
      state = ThemeMode.light;
    } else if (saved == 'dark') {
      state = ThemeMode.dark;
    } else {
      state = ThemeMode.system;
    }
  }

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    final raw = mode == ThemeMode.light
        ? 'light'
        : (mode == ThemeMode.dark ? 'dark' : 'system');
    await _storage.setThemeMode(raw);
  }
}

final themeModeProvider =
    StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier(ref.watch(localLedgerStorageProvider));
});

class LedgerState {
  final bool initializing;
  final ShopProfile shop;
  final List<Customer> customers;
  final List<LedgerEntry> entries;

  const LedgerState({
    this.initializing = true,
    required this.shop,
    this.customers = const [],
    this.entries = const [],
  });

  factory LedgerState.initial() => LedgerState(
        initializing: true,
        shop: ShopProfile.defaults(),
      );

  LedgerState copyWith({
    bool? initializing,
    ShopProfile? shop,
    List<Customer>? customers,
    List<LedgerEntry>? entries,
  }) {
    return LedgerState(
      initializing: initializing ?? this.initializing,
      shop: shop ?? this.shop,
      customers: customers ?? this.customers,
      entries: entries ?? this.entries,
    );
  }
}

class LedgerNotifier extends StateNotifier<LedgerState> {
  final LocalLedgerStorage _storage;

  LedgerNotifier(this._storage) : super(LedgerState.initial()) {
    _init();
  }

  Future<void> _init() async {
    final snap = await _storage.load();
    state = LedgerState(
      initializing: false,
      shop: snap.shop,
      customers: snap.customers,
      entries: snap.entries,
    );
  }

  Future<void> _persist() async {
    await _storage.save(
      LedgerSnapshot(
        shop: state.shop,
        customers: state.customers,
        entries: state.entries,
      ),
    );
  }

  Future<void> updateShop(ShopProfile shop) async {
    state = state.copyWith(shop: shop);
    await _persist();
  }

  Future<Customer> addCustomer({
    PartyType partyType = PartyType.customer,
    required String name,
    String phone = '',
    String note = '',
    DueScheduleType dueType = DueScheduleType.none,
    int dueDay = 7,
  }) async {
    final prefix = partyType == PartyType.vendor ? 'v_' : 'c_';
    final c = Customer(
      id: '$prefix${DateTime.now().microsecondsSinceEpoch}',
      partyType: partyType,
      name: name.trim(),
      phone: phone.trim(),
      note: note.trim(),
      dueType: dueType,
      dueDay: dueDay,
      createdAt: DateTime.now(),
    );
    state = state.copyWith(customers: [c, ...state.customers]);
    await _persist();
    return c;
  }

  Future<void> updateCustomer(Customer updated) async {
    state = state.copyWith(
      customers: state.customers
          .map((c) => c.id == updated.id ? updated : c)
          .toList(),
    );
    await _persist();
  }

  Future<void> deleteCustomer(String customerId) async {
    state = state.copyWith(
      customers: state.customers.where((c) => c.id != customerId).toList(),
      entries: state.entries.where((e) => e.customerId != customerId).toList(),
    );
    await _persist();
  }

  Future<void> addEntry({
    required String customerId,
    required LedgerEntryType type,
    required int amountPaise,
    required String itemDetails,
    String qtyNote = '',
    String paymentMode = '',
    String billPhotoBase64 = '',
    DateTime? createdAt,
  }) async {
    final entry = LedgerEntry(
      id: 'e_${DateTime.now().microsecondsSinceEpoch}',
      customerId: customerId,
      type: type,
      amountPaise: amountPaise,
      itemDetails: itemDetails.trim(),
      qtyNote: qtyNote.trim(),
      paymentMode: type == LedgerEntryType.payment ? paymentMode.trim() : '',
      billPhotoBase64: billPhotoBase64,
      createdAt: createdAt ?? DateTime.now(),
    );
    state = state.copyWith(entries: [entry, ...state.entries]);
    await _persist();
  }

  Future<void> updateEntry(LedgerEntry updated) async {
    state = state.copyWith(
      entries:
          state.entries.map((e) => e.id == updated.id ? updated : e).toList(),
    );
    await _persist();
  }

  Future<void> deleteEntry(String entryId) async {
    state = state.copyWith(
      entries: state.entries.where((e) => e.id != entryId).toList(),
    );
    await _persist();
  }

  String exportBackupJson() {
    return _storage.encodeJson(
      LedgerSnapshot(
        shop: state.shop,
        customers: state.customers,
        entries: state.entries,
      ),
    );
  }

  Future<void> importBackupJson(String raw) async {
    final snap = _storage.decodeJson(raw);
    state = LedgerState(
      initializing: false,
      shop: snap.shop,
      customers: snap.customers,
      entries: snap.entries,
    );
    await _persist();
  }

  Future<void> resetSampleData() async {
    final snap = LocalLedgerStorage.createSampleSnapshot();
    state = LedgerState(
      initializing: false,
      shop: snap.shop,
      customers: snap.customers,
      entries: snap.entries,
    );
    await _persist();
  }

  Future<void> clearAllData() async {
    state = state.copyWith(
      customers: const [],
      entries: const [],
    );
    await _persist();
  }
}

final ledgerProvider = StateNotifierProvider<LedgerNotifier, LedgerState>((ref) {
  return LedgerNotifier(ref.watch(localLedgerStorageProvider));
});
