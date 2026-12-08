import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../l10n/app_strings.dart';
import 'ledger_utils.dart';

class AppPalette {
  static const slate50 = Color(0xFFF8FAFC);
  static const slate100 = Color(0xFFF1F5F9);
  static const slate200 = Color(0xFFE2E8F0);
  static const slate400 = Color(0xFF94A3B8);
  static const slate500 = Color(0xFF64748B);
  static const slate600 = Color(0xFF475569);
  static const slate800 = Color(0xFF1E293B);
  static const slate900 = Color(0xFF0F172A);

  static const emerald50 = Color(0xFFECFDF5);
  static const emerald100 = Color(0xFFD1FAE5);
  static const emerald200 = Color(0xFFA7F3D0);
  static const emerald600 = Color(0xFF059669);
  static const emerald700 = Color(0xFF047857);
  static const teal500 = Color(0xFF14B8A6);
  static const teal700 = Color(0xFF0F766E);

  static const amber50 = Color(0xFFFFFBEB);
  static const amber100 = Color(0xFFFEF3C7);
  static const amber200 = Color(0xFFFDE68A);
  static const amber600 = Color(0xFFD97706);
  static const amber700 = Color(0xFFB45309);

  static const indigo50 = Color(0xFFEEF2FF);
  static const indigo200 = Color(0xFFC7D2FE);
  static const indigo600 = Color(0xFF4F46E5);
  static const indigo700 = Color(0xFF4338CA);
}

class AppColors {
  final bool isDark;
  final Color bg;
  final Color card;
  final Color cardAlt;
  final Color border;
  final Color divider;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color inputFill;
  final Color pillBg;
  final Color emeraldBg;
  final Color emeraldBorder;
  final Color emeraldText;
  final Color amberBg;
  final Color amberBorder;
  final Color amberText;
  final Color indigoBg;
  final Color indigoBorder;
  final Color indigoText;
  final Color dangerBg;
  final Color dangerBorder;
  final Color dangerText;

  const AppColors({
    required this.isDark,
    required this.bg,
    required this.card,
    required this.cardAlt,
    required this.border,
    required this.divider,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.inputFill,
    required this.pillBg,
    required this.emeraldBg,
    required this.emeraldBorder,
    required this.emeraldText,
    required this.amberBg,
    required this.amberBorder,
    required this.amberText,
    required this.indigoBg,
    required this.indigoBorder,
    required this.indigoText,
    required this.dangerBg,
    required this.dangerBorder,
    required this.dangerText,
  });

  factory AppColors.of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (!isDark) {
      return const AppColors(
        isDark: false,
        bg: AppPalette.slate50,
        card: Colors.white,
        cardAlt: AppPalette.slate50,
        border: AppPalette.slate200,
        divider: AppPalette.slate100,
        textPrimary: AppPalette.slate900,
        textSecondary: AppPalette.slate600,
        textMuted: AppPalette.slate400,
        inputFill: AppPalette.slate50,
        pillBg: AppPalette.slate100,
        emeraldBg: AppPalette.emerald50,
        emeraldBorder: AppPalette.emerald200,
        emeraldText: AppPalette.emerald700,
        amberBg: AppPalette.amber50,
        amberBorder: AppPalette.amber200,
        amberText: AppPalette.amber700,
        indigoBg: AppPalette.indigo50,
        indigoBorder: AppPalette.indigo200,
        indigoText: AppPalette.indigo700,
        dangerBg: Color(0xFFFFF1F2),
        dangerBorder: Color(0xFFFECDD3),
        dangerText: Color(0xFFBE123C),
      );
    }
    return const AppColors(
      isDark: true,
      bg: Color(0xFF0B1120),
      card: Color(0xFF131C31),
      cardAlt: Color(0xFF1A2540),
      border: Color(0xFF26334D),
      divider: Color(0xFF1E293B),
      textPrimary: Color(0xFFF1F5F9),
      textSecondary: Color(0xFFCBD5E1),
      textMuted: Color(0xFF94A3B8),
      inputFill: Color(0xFF0F172A),
      pillBg: Color(0xFF1E293B),
      emeraldBg: Color(0xFF064E3B),
      emeraldBorder: Color(0xFF047857),
      emeraldText: Color(0xFF6EE7B7),
      amberBg: Color(0xFF451A03),
      amberBorder: Color(0xFFB45309),
      amberText: Color(0xFFFCD34D),
      indigoBg: Color(0xFF1E1B4B),
      indigoBorder: Color(0xFF4338CA),
      indigoText: Color(0xFFA5B4FC),
      dangerBg: Color(0xFF4C0519),
      dangerBorder: Color(0xFF9F1239),
      dangerText: Color(0xFFFDA4AF),
    );
  }
}

String initialsOf(String name) {
  final parts =
      name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return 'C';
  if (parts.length == 1) {
    return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
  }
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

Color avatarColorFor(String key, {bool isVendor = false}) {
  const custPalette = [
    Color(0xFF0F172A),
    Color(0xFF059669),
    Color(0xFF0F766E),
    Color(0xFFD97706),
    Color(0xFF0284C7),
  ];
  const vendPalette = [
    Color(0xFF4F46E5),
    Color(0xFF4338CA),
    Color(0xFF7C3AED),
    Color(0xFF334155),
  ];
  final palette = isVendor ? vendPalette : custPalette;
  final hash = key.codeUnits.fold<int>(0, (a, b) => a + b);
  return palette[hash % palette.length];
}

class CustomerAvatar extends StatelessWidget {
  final String customerId;
  final String name;
  final bool isVendor;
  final double size;
  final double radius;
  final double fontSize;
  final Color? fallbackBg;

  const CustomerAvatar({
    super.key,
    required this.customerId,
    required this.name,
    this.isVendor = false,
    this.size = 42,
    this.radius = 14,
    this.fontSize = 13,
    this.fallbackBg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: fallbackBg ?? avatarColorFor(customerId, isVendor: isVendor),
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      child: Text(
        initialsOf(name),
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: fontSize,
        ),
      ),
    );
  }
}

String formatLedgerDateTime(DateTime dt) {
  final local = dt.toLocal();
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final targetDay = DateTime(local.year, local.month, local.day);
  final time = DateFormat('h:mm a').format(local);
  if (targetDay == today) return 'Today, $time';
  if (targetDay == today.subtract(const Duration(days: 1))) {
    return 'Yesterday, $time';
  }
  return '${DateFormat('d MMM').format(local)}, $time';
}

String formatShortDate(DateTime dt) {
  return DateFormat('dd MMM').format(dt.toLocal());
}

void showAppToast(BuildContext context, String msg) {
  if (!context.mounted) return;
  final colors = AppColors.of(context);
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        msg,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      backgroundColor:
          colors.isDark ? const Color(0xFF1E293B) : AppPalette.slate900,
    ),
  );
}

Future<void> showUpiQrDialog({
  required BuildContext context,
  required String upiId,
  required String shopName,
  int amountPaise = 0,
  String note = '',
}) async {
  final cleanUpi = upiId.trim();
  if (cleanUpi.isEmpty) return;
  final payload = buildUpiUri(
    upiId: cleanUpi,
    shopName: shopName,
    amountPaise: amountPaise,
    note: note,
  );
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(
        amountPaise > 0
            ? 'Scan & Pay ${formatPaise(amountPaise)}'
            : 'Scan & Pay $shopName',
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppPalette.slate200),
            ),
            child: QrImageView(
              data: payload,
              version: QrVersions.auto,
              size: 200,
              backgroundColor: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          SelectableText(
            cleanUpi,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'Scan with GPay, PhonePe, Paytm, or BHIM',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppPalette.slate500),
          ),
        ],
      ),
      actions: [
        TextButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: cleanUpi));
            if (ctx.mounted) {
              showAppToast(ctx, 'Copied UPI ID: $cleanUpi');
            }
          },
          icon: const Icon(Icons.copy_rounded, size: 16),
          label: const Text('Copy UPI ID'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppPalette.emerald600),
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Done'),
        ),
      ],
    ),
  );
}

/// Builds overflow-safe language picker menu items for [PopupMenuButton].
List<PopupMenuEntry<AppLang>> buildLanguageMenuItems(AppLang currentLang) {
  return AppLang.values
      .map(
        (l) => PopupMenuItem<AppLang>(
          value: l,
          child: Row(
            children: [
              Icon(
                l == currentLang
                    ? Icons.check_rounded
                    : Icons.translate_rounded,
                size: 16,
                color: l == currentLang ? AppPalette.emerald600 : null,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  l == AppLang.en
                      ? l.nativeName
                      : '${l.nativeName} (${l.englishName})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      )
      .toList();
}
