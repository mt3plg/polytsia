import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

// ілюстрація на кольоровому фоні
class EquipmentIllustration extends StatelessWidget {
  const EquipmentIllustration({
    super.key,
    required this.kind,
    required this.background,
    this.size = 64,
    this.radius = 14,
  });

  // файл з assets/illustrations: camera, laptop...
  final String kind;
  final Color background;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(radius)),
      child: SvgPicture.asset('assets/illustrations/$kind.svg'),
    );
  }
}
