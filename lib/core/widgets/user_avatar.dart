import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

// фото за посиланням, а поки вантажиться або нема фото — ініціали
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.initials, this.photoUrl, this.size = 56});

  final String initials;
  final String? photoUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = Center(
      child: Text(
        initials,
        style: TextStyle(color: Colors.white, fontSize: size * 0.36, fontWeight: FontWeight.w800),
      ),
    );
    return Container(
      width: size,
      height: size,
      // без ініціалів (сітка аватарок) — нейтральне тло, щоб не виглядало як помилка
      decoration: BoxDecoration(color: initials.isEmpty ? AppColors.line : AppColors.accent, shape: BoxShape.circle),
      clipBehavior: Clip.antiAlias,
      child: photoUrl == null
          ? fallback
          : Image.network(
              photoUrl!,
              fit: BoxFit.cover,
              loadingBuilder: (_, child, progress) => progress == null ? child : fallback,
              errorBuilder: (_, _, _) => fallback,
            ),
    );
  }
}
