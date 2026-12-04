import 'package:flutter/material.dart';

// річ з каталогу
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

  // інвентарний номер, типу ФТ-0142
  final String code;
  final String illustration;
  final Color background;
  final String room;
  final String availability;
  final Color? availabilityColor;
}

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

class UserProfile {
  const UserProfile({
    required this.fullName,
    required this.vocativeName,
    required this.initials,
    required this.group,
    required this.role,
    required this.email,
    required this.phone,
    required this.passId,
    required this.activeCount,
    required this.completedCount,
    required this.overdueCount,
    required this.isAdmin,
  });

  final String fullName;

  // для привітання: «Олександре»
  final String vocativeName;
  final String initials;
  final String group;
  final String role;
  final String email;
  final String phone;
  final String passId;
  final int activeCount;
  final int completedCount;
  final int overdueCount;
  final bool isAdmin;
}

// користувач з firebase auth, лише те що там зберігається
class AppUser {
  const AppUser({required this.uid, required this.email, this.displayName, this.photoUrl, this.emailVerified = false});

  final String uid;
  final String email;
  final String? displayName;
  final String? photoUrl;
  final bool emailVerified;

  // якщо імені нема, беремо початок пошти
  String get name => (displayName?.trim().isNotEmpty ?? false) ? displayName!.trim() : email.split('@').first;

  // номер пропуску — перші символи uid
  String get passId => 'ID ${uid.substring(0, uid.length < 8 ? uid.length : 8).toUpperCase()}';

  String get firstName => name.split(' ').first;

  String get initials {
    final parts = name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).take(2);
    return parts.map((p) => p[0].toUpperCase()).join();
  }
}
