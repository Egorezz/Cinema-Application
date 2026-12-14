import 'package:flutter/foundation.dart';

class HomeCarouselItem {
  const HomeCarouselItem({
    required this.key,
    required this.title,
    required this.onTap,
    this.posterPath,
    this.subtitle,
  });

  final Key key;
  final String title;
  final String? posterPath;
  final String? subtitle;
  final VoidCallback onTap;
}
