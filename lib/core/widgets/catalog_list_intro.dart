import 'package:flutter/material.dart';
import 'package:presby_hymns/core/theme/app_colors.dart';

/// One-line catalog description rendered as the top scrollable intro item
/// inside each catalog's list screen.
class CatalogListIntro extends StatelessWidget {
  final String text;

  const CatalogListIntro({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 2, 2, 10),
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 13,
          fontStyle: FontStyle.italic,
          color: AppColors.textMuted,
          height: 1.4,
        ),
      ),
    );
  }
}
