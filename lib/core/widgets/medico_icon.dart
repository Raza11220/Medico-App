import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

enum MedicoGlyph {
  back('back-091B48'),
  bell('bell-091B48'),
  calendar('calendar-00A5B4'),
  calendarMuted('calendar-647592'),
  chat('chat-FFFFFF'),
  check('check-00A5B4'),
  checkWhite('check-FFFFFF'),
  clock('clock-647592'),
  eye('eye-647592'),
  file('file-00A5B4'),
  fileMuted('file-647592'),
  heart('heart-00A5B4'),
  home('home-00A5B4'),
  homeMuted('home-647592'),
  mic('mic-FFFFFF'),
  person('person-00A5B4'),
  personNavy('person-091B48'),
  personMuted('person-647592'),
  phone('phone-FFFFFF'),
  plus('plus-00A5B4'),
  plusMuted('plus-647592'),
  search('search-647592'),
  send('send-FFFFFF'),
  shield('shield-00A5B4'),
  shieldMuted('shield-647592'),
  shieldWhite('shield-FFFFFF'),
  video('video-00A5B4'),
  videoWhite('video-FFFFFF');

  const MedicoGlyph(this.assetName);
  final String assetName;
  String get path => 'assets/icons/$assetName.svg';
}

class MedicoIcon extends StatelessWidget {
  const MedicoIcon(this.glyph, {super.key, this.size = 24, this.color});

  final MedicoGlyph glyph;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Center(
    widthFactor: 1,
    heightFactor: 1,
    child: SvgPicture.asset(
      glyph.path,
      width: size,
      height: size,
      matchTextDirection: glyph == MedicoGlyph.back,
      excludeFromSemantics: true,
      colorFilter: color == null
          ? null
          : ColorFilter.mode(color!, BlendMode.srcIn),
    ),
  );
}
