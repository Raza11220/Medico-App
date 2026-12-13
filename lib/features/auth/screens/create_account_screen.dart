import 'package:material_ui/material_ui.dart';

import 'package:medico/core/utils/navigation.dart';
import 'package:medico/core/widgets/action_tile.dart';
import 'package:medico/core/widgets/screen_layout.dart';
import 'package:medico/features/auth/screens/auth_screen.dart';

class CreateAccountScreen extends StatelessWidget {
  const CreateAccountScreen({super.key});

  @override
  Widget build(BuildContext context) => ScreenLayout('Create account', [
    Text(
      'How will you use Medico?',
      style: Theme.of(context).textTheme.headlineSmall,
    ),
    ActionTile(
      'Patient',
      'Find a doctor and manage visits',
      Icons.person_outline,
      () => pushScreen(context, const AuthScreen(isSignUp: true)),
    ),
    ActionTile(
      'Doctor',
      'Create an account and submit credentials for review',
      Icons.medical_services_outlined,
      () => pushScreen(context, const AuthScreen(isSignUp: true, apply: true)),
    ),
  ]);
}
