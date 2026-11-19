import 'package:flutter/material.dart';

/// Палітра «Полиці»: теплий «папір», чорнило та один сигнальний акцент.
abstract final class AppColors {
  static const paper = Color(0xFFF3F1EC);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF151515);
  static const ink2 = Color(0xFF6E6B65);
  static const ink3 = Color(0xFFA8A49B);
  static const line = Color(0xFFE3DFD6);
  static const accent = Color(0xFFFF5B2E);
  static const accentTint = Color(0xFFFFE4DA);

  /// Приглушений текст на темних (чорнильних) картках.
  static const onInkMuted = Color(0xFF9C9890);

  // статуси
  static const ok = Color(0xFF1E9E5A);
  static const warn = Color(0xFFD9950B);
  static const bad = Color(0xFFD63A2F);

  // фони ілюстрацій обладнання
  static const sky = Color(0xFFD9E3EF);
  static const sage = Color(0xFFDCE5D5);
  static const lilac = Color(0xFFE3DEEE);
  static const blush = Color(0xFFF2DCD3);
  static const sand = Color(0xFFEDE2CF);
  static const stone = Color(0xFFE4E1DA);
}
