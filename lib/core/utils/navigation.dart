import 'package:material_ui/material_ui.dart';

Future<T?> pushScreen<T>(BuildContext c, Widget screen) =>
    Navigator.of(c).push<T>(MaterialPageRoute(builder: (_) => screen));
