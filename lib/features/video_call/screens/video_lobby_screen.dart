import 'package:material_ui/material_ui.dart';

import 'package:medico/core/platform_support.dart';
import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/theme/app_colors.dart';
import 'package:medico/core/utils/date_format.dart';
import 'package:medico/core/utils/navigation.dart';
import 'package:medico/core/widgets/doctor_portrait.dart';
import 'package:medico/core/widgets/firestore_document.dart';
import 'package:medico/core/widgets/screen_layout.dart';
import 'package:medico/features/video_call/screens/video_call_screen.dart';

class VideoLobbyScreen extends StatelessWidget {
  const VideoLobbyScreen({super.key, required this.appointmentId});
  final String appointmentId;

  @override
  Widget build(BuildContext context) => ScreenLayout('Video lobby', [
    if (isWindowsDesktop)
      const Text('Join video consultations from a supported mobile device.')
    else ...[
      const Icon(
        Icons.video_camera_front_outlined,
        size: 84,
        color: AppColors.teal,
      ),
      FirestoreDocument(
        db.collection('appointments').doc(appointmentId),
        (d) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (d['doctorId'] is String)
              FirestoreDocument(
                db.collection('doctors').doc(d['doctorId']),
                (doctor) => doctor['isDemo'] == true
                    ? const Column(
                        children: [
                          Text('Demo preview'),
                          SizedBox(height: 8),
                          SizedBox(
                            height: 240,
                            child: FittedBox(
                              child: DoctorAvatar(
                                demo: true,
                                photo: DoctorPhoto.consultation,
                              ),
                            ),
                          ),
                        ],
                      )
                    : const SizedBox.shrink(),
              ),
            Text(
              formatVisitTime(context, d['startAt']),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'Choose a private space. Allow camera and microphone access when prompted.',
              ),
            ),
            FilledButton(
              onPressed: d['status'] != 'confirmed'
                  ? null
                  : () => pushScreen(
                      context,
                      VideoCallScreen(appointmentId: appointmentId),
                    ),
              child: const Text('Join consultation'),
            ),
          ],
        ),
      ),
    ],
  ]);
}
