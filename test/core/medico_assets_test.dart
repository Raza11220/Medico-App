import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/widgets/doctor_portrait.dart';
import 'package:medico/core/widgets/medico_icon.dart';
import 'package:medico/features/doctor_directory/screens/doctor_profile_screen.dart';
import 'package:medico/features/visit_assistant/screens/skin_photo_screen.dart';
import 'package:medico/features/visit_assistant/screens/visit_assistant_screen.dart';

void main() {
  testWidgets('Every Medico glyph resolves and decodes from the asset bundle', (
    tester,
  ) async {
    await tester.runAsync(() async {
      for (final glyph in MedicoGlyph.values) {
        final picture = await vg.loadPicture(
          SvgStringLoader(await rootBundle.loadString(glyph.path)),
          null,
        );
        expect(picture.size.isEmpty, isFalse, reason: glyph.path);
        picture.picture.dispose();
      }
    });
  });
  testWidgets('Only demo doctors receive the sample portrait', (tester) async {
    for (final demo in [false, true]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: DoctorAvatar(demo: demo, photo: DoctorPhoto.profile),
          ),
        ),
      );
      expect(find.byType(Image), demo ? findsOneWidget : findsNothing);
    }
  });
  testWidgets('Portrait sizes resolve to bundled PNGs', (tester) async {
    await tester.runAsync(() async {
      for (final path in [
        for (final photo in DoctorPhoto.values) photo.path,
        'assets/images/doctor-portrait.png',
        'assets/images/medical-kit-3d.png',
        'assets/images/medico-logo.png',
      ]) {
        final bytes = await rootBundle.load(path);
        expect(bytes.getUint32(0), 0x89504e47, reason: path);
      }
    });
  });
  testWidgets('Photo selection can be cancelled without submitting notes', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: VisitAssistantScreen()));
    await tester.enterText(
      find.byType(EditableText).first,
      'Question for the doctor',
    );
    await tester.ensureVisible(find.text('Check a skin photo'));
    await tester.tap(find.text('Check a skin photo'));
    await tester.pumpAndSettle();
    expect(find.byType(SkinPhotoScreen), findsOneWidget);
    Navigator.of(tester.element(find.byType(SkinPhotoScreen))).pop();
    await tester.pumpAndSettle();
    expect(find.text('Question for the doctor'), findsOneWidget);
  });
  testWidgets('Demo portrait and booking action fit on a narrow phone', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      const MaterialApp(
        home: DoctorProfileScreen(
          doctorId: 'sample',
          data: {
            'name': 'Sample doctor',
            'isDemo': true,
            'specialty': 'Family medicine',
          },
        ),
      ),
    );
    expect(find.byType(DoctorAvatar), findsOneWidget);
    expect(find.text('View available slots'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
