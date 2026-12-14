import 'package:equatable/equatable.dart';

class CatalogGenre extends Equatable {
  const CatalogGenre({required this.id, required this.name});

  final int id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}
