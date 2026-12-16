import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

// фото з firebase storage (кешується на пристрої) або щойно вибране, ще не завантажене
class AppPhoto extends StatelessWidget {
  const AppPhoto(this.source, {super.key, this.fit = BoxFit.cover, this.placeholder, this.cacheWidth});

  // https-посилання або шлях до файлу на пристрої
  final String source;
  final BoxFit fit;

  // поки вантажиться або якщо не вдалося — що показати замість фото
  final Widget? placeholder;

  // розмір декодування в пікселях: мініатюри не тримають у пам’яті повне фото
  final int? cacheWidth;

  bool get isRemote => source.startsWith('http');

  @override
  Widget build(BuildContext context) {
    final fallback = placeholder ?? const SizedBox.shrink();
    if (!isRemote) {
      return Image.file(File(source), fit: fit, cacheWidth: cacheWidth, errorBuilder: (_, _, _) => fallback);
    }
    return CachedNetworkImage(
      imageUrl: source,
      fit: fit,
      memCacheWidth: cacheWidth,
      fadeInDuration: const Duration(milliseconds: 150),
      placeholder: (_, _) => fallback,
      errorWidget: (_, _, _) => fallback,
    );
  }
}
