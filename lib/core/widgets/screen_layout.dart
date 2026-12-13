import 'package:material_ui/material_ui.dart';

class ScreenLayout extends StatelessWidget {
  const ScreenLayout(this.title, this.items, {super.key, this.actions});
  final String title;
  final List<Widget> items;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title), actions: actions),
    body: SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 660),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              for (final item in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: item,
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
