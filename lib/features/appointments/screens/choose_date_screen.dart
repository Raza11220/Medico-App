import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/utils/navigation.dart';
import 'package:medico/core/widgets/action_tile.dart';
import 'package:medico/core/widgets/doctor_portrait.dart';
import 'package:medico/core/widgets/screen_layout.dart';
import 'package:medico/features/appointments/screens/choose_time_screen.dart';

class ChooseDateScreen extends StatelessWidget {
  const ChooseDateScreen({
    super.key,
    required this.doctorId,
    required this.doctorName,
    required this.isDemo,
    this.replaceId,
  });
  final String doctorId, doctorName;
  final bool isDemo;
  final String? replaceId;

  @override
  Widget build(BuildContext context) => ScreenLayout('Choose a date', [
    ListTile(
      contentPadding: EdgeInsets.zero,
      leading: DoctorAvatar(demo: isDemo, photo: DoctorPhoto.booking),
      title: Text(doctorName, style: Theme.of(context).textTheme.titleLarge),
      subtitle: isDemo ? const Text('Demo profile') : null,
    ),
    const Text('Available days in your local time zone'),
    StreamBuilder<QuerySnapshot<DocumentData>>(
      stream: db
          .collection('doctors')
          .doc(doctorId)
          .collection('slots')
          .where('startAt', isGreaterThan: Timestamp.now())
          .orderBy('startAt')
          .snapshots(),
      builder: (_, s) {
        if (s.hasError) return const Text('Unable to load availability.');
        if (!s.hasData) return const Center(child: CircularProgressIndicator());
        final days = <DateTime, int>{};
        for (final doc in s.data!.docs) {
          final d = doc.data();
          if (d['status'] != 'available' || d['startAt'] is! Timestamp) {
            continue;
          }
          final date = DateUtils.dateOnly((d['startAt'] as Timestamp).toDate());
          days.update(date, (v) => v + 1, ifAbsent: () => 1);
        }
        if (days.isEmpty) return const Text('No available dates yet.');
        return Column(
          children: [
            for (final day in days.entries)
              ActionTile(
                MaterialLocalizations.of(context).formatFullDate(day.key),
                '${day.value} available',
                Icons.event_outlined,
                () => pushScreen(
                  context,
                  ChooseTimeScreen(
                    doctorId: doctorId,
                    doctorName: doctorName,
                    isDemo: isDemo,
                    day: day.key,
                    replaceId: replaceId,
                  ),
                ),
              ),
          ],
        );
      },
    ),
  ]);
}
