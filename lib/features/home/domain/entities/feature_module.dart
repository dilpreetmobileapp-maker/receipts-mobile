import 'package:flutter/material.dart';

/// A launchable workspace module shown on the home dashboard.
class FeatureModule {
  const FeatureModule({
    required this.id,
    required this.initials,
    required this.title,
    required this.description,
    required this.accentColor,
    required this.borderColor,
    this.isActive = true,
    this.isFavorite = false,
  });

  final String id;
  final String initials;
  final String title;
  final String description;
  final Color accentColor;
  final Color borderColor;
  final bool isActive;
  final bool isFavorite;

  FeatureModule copyWith({bool? isFavorite, bool? isActive}) {
    return FeatureModule(
      id: id,
      initials: initials,
      title: title,
      description: description,
      accentColor: accentColor,
      borderColor: borderColor,
      isActive: isActive ?? this.isActive,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}
