import 'package:flutter/material.dart';

/// Одиниця спільного обладнання.
class Equipment {
  const Equipment({
    required this.name,
    required this.category,
    required this.code,
    required this.illustration,
    required this.background,
    required this.room,
    this.availability = 'Вільно',
    this.availabilityColor,
  });

  final String name;
  final String category;

  /// Інвентарний номер, наприклад «ФТ-0142».
  final String code;
  final String illustration;
  final Color background;
  final String room;
  final String availability;
  final Color? availabilityColor;
}

/// Бронювання обладнання користувачем.
class Booking {
  const Booking({
    required this.equipment,
    required this.weekday,
    required this.day,
    required this.time,
    required this.status,
    required this.statusColor,
  });

  final Equipment equipment;
  final String weekday;
  final String day;
  final String time;
  final String status;
  final Color statusColor;
}

/// Профіль поточного користувача.
class UserProfile {
  const UserProfile({
    required this.fullName,
    required this.vocativeName,
    required this.initials,
    required this.group,
    required this.role,
    required this.email,
    required this.passId,
    required this.activeCount,
    required this.completedCount,
    required this.overdueCount,
    required this.isAdmin,
  });

  final String fullName;

  /// Ім'я у кличному відмінку для привітання: «Олександре».
  final String vocativeName;
  final String initials;
  final String group;
  final String role;
  final String email;
  final String passId;
  final int activeCount;
  final int completedCount;
  final int overdueCount;
  final bool isAdmin;
}
