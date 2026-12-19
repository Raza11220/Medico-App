import 'package:material_ui/material_ui.dart';
import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/services/session_service.dart';

class VisitParticipant extends StatefulWidget {
  const VisitParticipant({
    super.key,
    required this.appointmentId,
    required this.fallback,
  });
  final String appointmentId, fallback;

  @override
  State<VisitParticipant> createState() => _VisitParticipantState();
}

class _VisitParticipantState extends State<VisitParticipant> {
  late final Future<DocumentData?> details = _load();
  Future<DocumentData?> _load() async {
    final uid = account.uid;
    final visit =
        (await db.collection('appointments').doc(widget.appointmentId).get())
            .data();
    if (visit == null) return null;
    if (visit['doctorId'] == uid) return {'name': visit['patientName']};
    final id = visit['doctorId'];
    if (visit['patientId'] != uid ||
        id is! String ||
        id.isEmpty ||
        id.contains('/')) {
      return null;
    }
    return (await db.collection('doctors').doc(id).get()).data();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<DocumentData?>(
    future: details,
    builder: (context, snapshot) {
      final name = snapshot.data?['name'];
      final specialty = snapshot.data?['specialty'];
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name is String && name.isNotEmpty ? name : widget.fallback,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 17),
          ),
          if (specialty is String && specialty.isNotEmpty)
            Text(
              specialty,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12),
            ),
        ],
      );
    },
  );
}
