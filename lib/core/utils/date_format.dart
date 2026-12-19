import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

String formatVisitTime(BuildContext c, dynamic t) {
  if (t is! Timestamp) return 'Pending';
  final d = t.toDate().toLocal();
  return '${MaterialLocalizations.of(c).formatMediumDate(d)}  \u2022  ${TimeOfDay.fromDateTime(d).format(c)}';
}
