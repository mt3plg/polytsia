import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'app_photo.dart';

// мініатюра обладнання: фото з firebase storage (кешується на пристрої),
// а якщо фото немає або воно ще вантажиться — ілюстрація на кольоровому фоні
class EquipmentIllustration extends StatelessWidget {
  const EquipmentIllustration({
    super.key,
    required this.kind,
    required this.background,
    this.photoUrl,
    this.size = 64,
    this.radius = 14,
  });

  // файл з assets/illustrations: camera, laptop...
  final String kind;
  final Color background;

  // посилання на мініатюру обкладинки (400 px)
  final String? photoUrl;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final illustration = SvgPicture.asset('assets/illustrations/$kind.svg');
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(radius)),
      clipBehavior: Clip.antiAlias,
      child: photoUrl == null
          ? illustration
          : AppPhoto(photoUrl!, placeholder: illustration, cacheWidth: (size * 3).round()),
    );
  }
}
