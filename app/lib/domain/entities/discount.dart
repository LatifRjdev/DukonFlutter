import 'package:equatable/equatable.dart';

/// A discount the owner set up for the store.
class Discount extends Equatable {
  final String id;
  final String name;
  final bool isPercentage;
  final double value;

  /// The smallest order it is for, or 0.
  final double minTotal;

  const Discount({
    required this.id,
    required this.name,
    required this.isPercentage,
    required this.value,
    this.minTotal = 0,
  });

  @override
  List<Object?> get props => [id, name, isPercentage, value, minTotal];
}
