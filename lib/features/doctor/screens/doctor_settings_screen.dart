import 'package:material_ui/material_ui.dart';

import 'package:medico/core/utils/navigation.dart';
import 'package:medico/core/widgets/action_tile.dart';
import 'package:medico/core/widgets/profile_photo.dart';
import 'package:medico/core/widgets/screen_layout.dart';
import 'package:medico/features/auth/screens/reset_password_screen.dart';
import 'package:medico/features/doctor/screens/earnings_screen.dart';
import 'package:medico/features/doctor/screens/professional_profile_screen.dart';
import 'package:medico/features/notifications/screens/notifications_screen.dart';
import 'package:medico/features/support/screens/help_screen.dart';

class DoctorSettingsScreen extends StatelessWidget {
  const DoctorSettingsScreen(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context) => ScreenLayout('Doctor settings', [
    const ProfilePhoto(),
    ActionTile(
      'Public profile',
      'Consultation fees and experience',
      Icons.badge_outlined,
      () => pushScreen(context, ProfessionalProfileScreen(id)),
    ),
    ActionTile(
      'Earnings',
      'Completed consultations',
      Icons.payments_outlined,
      () => pushScreen(context, EarningsScreen(id)),
    ),
    ActionTile(
      'Notifications',
      'Alerts and preferences',
      Icons.notifications_outlined,
      () => pushScreen(context, const NotificationsScreen()),
    ),
    ActionTile(
      'Help & complaints',
      'Contact Medico support',
      Icons.help_outline,
      () => pushScreen(context, const HelpScreen()),
    ),
    ActionTile(
      'Password',
      'Request a reset link',
      Icons.lock_outline,
      () => pushScreen(context, const ResetPasswordScreen(fromSettings: true)),
    ),
  ]);
}
