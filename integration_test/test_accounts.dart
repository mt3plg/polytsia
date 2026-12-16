import 'package:polytsia/core/data/demo_data.dart';
import 'package:polytsia/core/data/models/models.dart';

// тестові акаунти для сценаріїв на симуляторі (seed_firestore_test, lab6_flow_test)

// пароль усіх тестових акаунтів (пошти — у домені example.com)
const testPassword = 'Polytsia2026';

// o.kovalenko міг лишитися зі зміненим паролем після auth_flow_test
const testPasswords = [testPassword, 'Polytsia2027!'];

typedef TestPerson = ({String email, String name, String group, UserRole role});

const labAccount = (
  email: 'o.dmytruk@example.com',
  name: DemoData.labAssistant,
  group: '',
  role: UserRole.labAssistant,
);
const studentAccount = (
  email: 'o.kovalenko@example.com',
  name: 'Олександр Коваленко',
  group: 'ПЗ-31',
  role: UserRole.student,
);

// автори «чужих» бронювань з DemoData.othersBookings
const otherAccounts = <String, TestPerson>{
  'Анна Литвин': (email: 'a.lytvyn@example.com', name: 'Анна Литвин', group: 'ПЗ-32', role: UserRole.student),
  'Олег Савчук': (email: 'o.savchuk@example.com', name: 'Олег Савчук', group: 'ПЗ-34', role: UserRole.teacher),
  'Марія Шевчук': (email: 'm.shevchuk@example.com', name: 'Марія Шевчук', group: 'ПЗ-31', role: UserRole.student),
  'Іван Бондар': (email: 'i.bondar@example.com', name: 'Іван Бондар', group: 'ПЗ-33', role: UserRole.student),
  'Софія Мельник': (email: 's.melnyk@example.com', name: 'Софія Мельник', group: 'ПЗ-35', role: UserRole.student),
};
