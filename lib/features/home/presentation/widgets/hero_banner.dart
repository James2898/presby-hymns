import 'package:flutter/material.dart';
import 'package:presby_hymns/core/theme/app_colors.dart';

class HeroBanner extends StatelessWidget {
  final bool compact;

  const HeroBanner({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final logoSize = compact ? 34.0 : 44.0;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primaryDark),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 14 : 18,
        vertical: compact ? 10 : 14,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: logoSize,
            height: logoSize,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.accent, width: 1.5),
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/images/app_logo.png',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Center(
                    child: Icon(
                      Icons.church_rounded,
                      color: AppColors.primary,
                      size: compact ? 20 : 24,
                    ),
                  );
                },
              ),
            ),
          ),
          SizedBox(height: compact ? 6 : 8),
          Text(
            'PRESBYTERIAN HYMNS',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Space Grotesk',
              fontSize: compact ? 18 : 20,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'BILINGUAL HYMNAL & CHORDS',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: compact ? 9.5 : 10.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.0,
              color: AppColors.accentOnDark,
            ),
          ),
        ],
      ),
    );
  }
}
