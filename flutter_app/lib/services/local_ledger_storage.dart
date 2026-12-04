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
        // Fallback to clean empty ledger if local JSON was malformed
      }
    }
    return createEmptySnapshot();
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

  static LedgerSnapshot createEmptySnapshot() {
    return LedgerSnapshot(
      shop: ShopProfile.defaults(),
      customers: const [],
      entries: const [],
    );
  }
}
