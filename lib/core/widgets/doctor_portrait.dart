import 'package:material_ui/material_ui.dart';

import 'package:medico/core/widgets/medico_icon.dart';

enum DoctorPhoto {
  upcoming('01', 54, 57),
  directory('02', 60, 67),
  profile('03', 150, 210),
  booking('04', 53, 57),
  details('05', 60, 68),
  visits('06', 55, 60),
  consultation('07', 366, 548),
  prescription('08', 46, 51);

  const DoctorPhoto(this.crop, this.width, this.height);
  final String crop;
  final double width, height;
  String get path => 'assets/images/doctor-crop-$crop.png';
}

/// The design portrait belongs only to demo accounts.
class DoctorAvatar extends StatelessWidget {
  const DoctorAvatar({super.key, required this.demo, required this.photo});
  final bool demo;
  final DoctorPhoto photo;

  @override
  Widget build(BuildContext context) {
    if (!demo) {
      final large = photo == DoctorPhoto.profile;
      return CircleAvatar(
        radius: large ? 44 : 24,
        backgroundColor: const Color(0xFFE1F5F4),
        child: MedicoIcon(MedicoGlyph.person, size: large ? 40 : 24),
      );
    }
    final highDensity = MediaQuery.devicePixelRatioOf(context) > 2;
    return ClipRRect(
      borderRadius: BorderRadius.circular(photo.width >= 150 ? 20 : 14),
      child: Image.asset(
        highDensity && photo == DoctorPhoto.profile
            ? 'assets/images/doctor-portrait.png'
            : photo.path,
        width: photo.width,
        height: photo.height,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        excludeFromSemantics: true,
      ),
    );
  }
}
