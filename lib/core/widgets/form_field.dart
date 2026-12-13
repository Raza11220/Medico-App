import 'package:material_ui/material_ui.dart';

Widget buildTextField(
  String label,
  ValueChanged<String> changed, {
  String initial = '',
  int limit = 100,
  int lines = 1,
  bool number = false,
}) => TextFormField(
  initialValue: initial,
  maxLength: limit,
  maxLines: lines,
  keyboardType: number ? TextInputType.number : null,
  onChanged: (s) => changed(s.trim()),
  decoration: InputDecoration(
    labelText: label,
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
  ),
);
