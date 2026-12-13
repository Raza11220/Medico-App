import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/utils/feedback.dart';

class AsyncButton extends StatefulWidget {
  const AsyncButton(this.label, this.run, {super.key});
  final String label;
  final Future<void> Function() run;

  @override
  State<AsyncButton> createState() => _AsyncButtonState();
}

class _AsyncButtonState extends State<AsyncButton> {
  bool busy = false;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: busy
        ? null
        : () async {
            setState(() => busy = true);
            try {
              await widget.run();
            } on FirebaseException catch (e) {
              if (context.mounted) {
                showMessage(
                  context,
                  'Could not finish (${e.code}). Please try again.',
                );
              }
            } on StateError catch (e) {
              if (context.mounted) showMessage(context, e.message);
            } catch (_) {
              if (context.mounted) {
                showMessage(
                  context,
                  'Unable to finish. Check your connection and retry.',
                );
              }
            } finally {
              if (mounted) setState(() => busy = false);
            }
          },
    child: Text(busy ? 'Please wait…' : widget.label),
  );
}
