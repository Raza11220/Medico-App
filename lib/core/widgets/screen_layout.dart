import 'package:material_ui/material_ui.dart';

import 'package:medico/core/widgets/medico_icon.dart';

class ScreenLayout extends StatelessWidget {
  const ScreenLayout(this.title, this.items, {super.key, this.actions});
  final String title;
  final List<Widget> items;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: Navigator.canPop(context)
          ? IconButton(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: () => Navigator.maybePop(context),
              icon: const MedicoIcon(MedicoGlyph.back),
            )
          : null,
      title: Text(title),
      actions: actions,
    ),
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
