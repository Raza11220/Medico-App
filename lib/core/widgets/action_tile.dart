import 'package:material_ui/material_ui.dart';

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
        child: Icon(icon),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: detail.isEmpty ? null : Text(detail),
      trailing: tap == null ? null : const Icon(Icons.chevron_right),
      onTap: tap,
    ),
  );
}
