import 'package:equatable/equatable.dart';

// категорія обладнання зі специфікації лр2: назва, іконка, порядок відображення.
// icon — назва ілюстрації з assets/illustrations, такою ж малюються речі цієї категорії
class Category extends Equatable {
  const Category({required this.id, required this.name, required this.icon, required this.order});

  final String id;
  final String name;
  final String icon;
  final int order;

  @override
  List<Object?> get props => [id, name, icon, order];
}
