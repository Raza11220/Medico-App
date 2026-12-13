import 'package:material_ui/material_ui.dart';

import 'package:medico/core/widgets/medico_icon.dart';

class ActionTile extends StatelessWidget {
  const ActionTile(this.title, this.detail, this.icon, this.tap, {super.key});
  final String title, detail;
  final IconData icon;
  final VoidCallback? tap;

  @override
  Widget build(BuildContext context) => Card(
    elevation: 0,
    color: Colors.white,
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      leading: CircleAvatar(
        backgroundColor: const Color(0xffddf5f5),
        foregroundColor: const Color(0xff006970),
        child: switch (icon) {
          Icons.calendar_today_outlined ||
          Icons.event_outlined ||
          Icons.event_note => const MedicoIcon(MedicoGlyph.calendar),
          Icons.verified_outlined || Icons.medical_services_outlined =>
            const MedicoIcon(MedicoGlyph.shield),
          Icons.lock_outline => const MedicoIcon(MedicoGlyph.shieldMuted),
          Icons.person_outline ||
          Icons.badge_outlined => const MedicoIcon(MedicoGlyph.personNavy),
          Icons.notifications_outlined => const MedicoIcon(MedicoGlyph.bell),
          Icons.folder_outlined ||
          Icons.description_outlined => const MedicoIcon(MedicoGlyph.file),
          Icons.chat_outlined => const MedicoIcon(
            MedicoGlyph.chat,
            color: Color(0xff006970),
          ),
          Icons.videocam_outlined => const MedicoIcon(MedicoGlyph.video),
          Icons.add_a_photo_outlined => const MedicoIcon(MedicoGlyph.plus),
          _ => Icon(icon),
        },
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: detail.isEmpty ? null : Text(detail),
      trailing: tap == null ? null : const Icon(Icons.chevron_right),
      onTap: tap,
    ),
  );
}
