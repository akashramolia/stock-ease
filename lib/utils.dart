import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'data/db.dart';
import 'theme.dart';

final _money = NumberFormat('#,##,##0.##', 'en_IN');
final _qty = NumberFormat('#,##0.###', 'en_IN');

String money(num v) {
  final neg = v < 0;
  final s = '${Db.I.currency}${_money.format(v.abs())}';
  return neg ? '-$s' : s;
}

String qty(num v) => _qty.format(v);

String dateText(DateTime d) => DateFormat('d MMM yyyy').format(d);
String dateTimeText(DateTime d) => DateFormat('d MMM yyyy, h:mm a').format(d);
String shortDay(DateTime d) => DateFormat('E').format(d);

double parseNum(String s) => double.tryParse(s.replaceAll(',', '').trim()) ?? 0;

String greeting() {
  final h = DateTime.now().hour;
  if (h < 12) return 'Good morning';
  if (h < 17) return 'Good afternoon';
  return 'Good evening';
}

void showMsg(BuildContext context, String text, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Row(
        children: [
          Icon(error ? Icons.error_outline : Icons.check_circle_outline,
              color: error ? AppColors.goldLight : Colors.white),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
      backgroundColor: error ? AppColors.red : AppColors.primaryDark,
    ));
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  String yes = 'Yes',
  bool danger = false,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('No')),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(90, 44),
            backgroundColor: danger ? AppColors.red : AppColors.primary,
          ),
          onPressed: () => Navigator.pop(c, true),
          child: Text(yes),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// Start of today, this week, this month.
DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);
