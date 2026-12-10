import 'package:flutter/material.dart';
import 'package:presby_hymns/core/theme/app_colors.dart';

class CatalogCard extends StatelessWidget {
  final String title;
  final Widget? leadingIcon;
  final String? description;
  final int? count;
  final String? countLabel;
  final IconData countIcon;
  final String? badgeText;
  final Color primaryColor;
  final Color topBarColor;
  final Color badgeBackgroundColor;
  final Color badgeTextColor;
  final String buttonLabel;
  final VoidCallback? onTap;
  final bool enabled;
  final bool compact;

  const CatalogCard({
    super.key,
    required this.title,
    this.leadingIcon,
    this.description,
    this.count,
    this.countLabel,
    this.countIcon = Icons.library_music,
    this.badgeText,
    required this.primaryColor,
    required this.topBarColor,
    this.badgeBackgroundColor = AppColors.primaryTint,
    this.badgeTextColor = AppColors.primary,
    required this.buttonLabel,
    this.onTap,
    this.enabled = true,
    this.compact = false,
  });

  bool get _isInteractive => enabled && onTap != null;

  @override
  Widget build(BuildContext context) {
    final hasCount =
        count != null && countLabel != null && countLabel!.isNotEmpty;
    final hasBadge = badgeText != null && badgeText!.isNotEmpty;
    final showTopMetaRow = hasCount || hasBadge;

    final effectiveTopBarColor = _isInteractive
        ? topBarColor
        : AppColors.borderStrong;
    final effectiveTitleColor = _isInteractive
        ? primaryColor
        : AppColors.textMuted;
    final effectiveCardColor = _isInteractive
        ? AppColors.surface
        : AppColors.surface;

    return Semantics(
      enabled: _isInteractive,
      container: true,
      child: Container(
        decoration: BoxDecoration(
          color: effectiveCardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _isInteractive ? AppColors.border : AppColors.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _isInteractive ? onTap : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(height: 3.5, color: effectiveTopBarColor),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 13 : 15,
                    vertical: compact ? 8 : 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (showTopMetaRow) ...[
                        Row(
                          mainAxisAlignment: hasCount
                              ? MainAxisAlignment.spaceBetween
                              : MainAxisAlignment.end,
                          children: [
                            if (hasCount)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    countIcon,
                                    size: 14,
                                    color: effectiveTitleColor,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '$count $countLabel',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            if (hasBadge)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: badgeBackgroundColor,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  badgeText!,
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.4,
                                    color: badgeTextColor,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        SizedBox(height: compact ? 6 : 8),
                      ],
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          if (leadingIcon != null) ...[
                            leadingIcon!,
                            SizedBox(width: compact ? 8 : 10),
                          ],
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Space Grotesk',
                                fontSize: compact ? 15.5 : 17,
                                fontWeight: FontWeight.w700,
                                color: effectiveTitleColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (description != null &&
                          description!.trim().isNotEmpty) ...[
                        SizedBox(height: compact ? 2 : 3),
                        Text(
                          description!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: compact ? 11.5 : 12,
                            height: compact ? 1.25 : 1.35,
                            fontStyle: FontStyle.italic,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                      SizedBox(height: compact ? 8 : 11),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: AppColors.surfaceSubtle,
                            disabledForegroundColor: AppColors.textMuted,
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            padding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: compact ? 8 : 10,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            elevation: 0,
                          ),
                          onPressed: _isInteractive ? onTap : null,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                child: Text(
                                  buttonLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: compact ? 12.5 : 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (_isInteractive) ...[
                                const SizedBox(width: 6),
                                Icon(
                                  Icons.arrow_forward_rounded,
                                  size: compact ? 15 : 16,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
