import 'package:flutter/material.dart';
import 'package:presby_hymns/core/theme/app_colors.dart';
import 'package:presby_hymns/features/report/models/report_models.dart';
import 'package:presby_hymns/features/report/widgets/report_overflow_menu.dart';

class ReaderHeader extends StatelessWidget implements PreferredSizeWidget {
  final String currentLang;
  final bool isUnnumbered;
  final ValueChanged<String> onLanguageChanged;
  final int? hymnNumber;
  final String hymnTitle;
  final String soundingKey;
  final String originalKey;
  final int capo;
  final VoidCallback? onPreviousHymn;
  final VoidCallback? onNextHymn;
  final int? prevHymnNumber;
  final int? nextHymnNumber;

  const ReaderHeader({
    super.key,
    required this.currentLang,
    required this.isUnnumbered,
    required this.onLanguageChanged,
    this.hymnNumber,
    required this.hymnTitle,
    required this.soundingKey,
    required this.originalKey,
    required this.capo,
    this.onPreviousHymn,
    this.onNextHymn,
    this.prevHymnNumber,
    this.nextHymnNumber,
  });

  @override
  Size get preferredSize => const Size.fromHeight(60.0);

  @override
  Widget build(BuildContext context) {
    const primaryColor = AppColors.primary;

    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: primaryColor),
        onPressed: () => Navigator.of(context).maybePop(),
        tooltip: 'Back',
      ),
      titleSpacing: 0,
      title: isUnnumbered
          ? const Text(
              'Presbyterian Hymns',
              style: TextStyle(
                fontFamily: 'Space Grotesk',
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: primaryColor,
                letterSpacing: 0.5,
              ),
            )
          : Container(
              height: 36,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: AppColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _LangButton(
                    label: 'English',
                    isSelected: currentLang.toUpperCase() == 'EN',
                    onTap: () => onLanguageChanged('EN'),
                  ),
                  _LangButton(
                    label: 'Tagalog',
                    isSelected: currentLang.toUpperCase() == 'TL',
                    onTap: () => onLanguageChanged('TL'),
                  ),
                ],
              ),
            ),
      actions: [
        if (hymnNumber != null) ...[
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 16),
            color: onPreviousHymn != null ? primaryColor : AppColors.borderStrong,
            tooltip: onPreviousHymn != null ? 'Previous Hymn (#$prevHymnNumber)' : 'No Previous Hymn',
            onPressed: onPreviousHymn,
          ),
          IconButton(
            icon: const Icon(Icons.arrow_forward_ios, size: 16),
            color: onNextHymn != null ? primaryColor : AppColors.borderStrong,
            tooltip: onNextHymn != null ? 'Next Hymn (#$nextHymnNumber)' : 'No Next Hymn',
            onPressed: onNextHymn,
          ),
        ],
        ReportOverflowMenu(
          reportContext: ReportContext.hymn(
            hymnNumber: hymnNumber,
            isUnnumbered: isUnnumbered,
            hymnTitle: hymnTitle,
            language: currentLang,
            soundingKey: soundingKey,
            originalKey: originalKey,
            capo: capo,
          ),
        ),
      ],
    );
  }
}

class _LangButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _LangButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected ? Colors.white : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}