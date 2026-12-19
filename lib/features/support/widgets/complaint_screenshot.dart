import 'package:material_ui/material_ui.dart';

import 'package:medico/core/services/firestore_service.dart';
import 'package:medico/core/services/private_photo_service.dart';
import 'package:medico/core/widgets/async_button.dart';

class ComplaintScreenshot extends StatelessWidget {
  const ComplaintScreenshot(this.ticket, {super.key});
  final FirestoreRow ticket;

  @override
  Widget build(BuildContext context) =>
      AsyncButton('View screenshot', () async {
        final bytes = await readPrivatePhoto(
          ticket.reference.collection('assets').doc('screenshot'),
        );
        if (bytes == null) throw StateError('Screenshot unavailable.');
        if (!context.mounted) return;
        await showDialog<void>(
          context: context,
          builder: (ctx) => Dialog(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: InteractiveViewer(
                    child: Image.memory(
                      bytes,
                      fit: BoxFit.contain,
                      cacheWidth: 1400,
                      errorBuilder: (_, _, _) =>
                          const Text('Screenshot unavailable.'),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Close'),
                ),
              ],
            ),
          ),
        );
      });
}
