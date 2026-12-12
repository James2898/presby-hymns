import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:presby_hymns/core/theme/app_colors.dart';

import '../models/report_models.dart';
import '../providers/report_providers.dart';
import '../services/report_service.dart';

Future<void> showReportIssueSheet(
  BuildContext context, {
  required ReportContext reportContext,
  ReportCategory? initialCategory,
  String? initialDescription,
}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final result = await showModalBottomSheet<({bool submitted, bool isTagalog})>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (_) => ReportIssueSheet(
      reportContext: reportContext,
      initialCategory: initialCategory,
      initialDescription: initialDescription,
    ),
  );

  if (result != null &&
      result.submitted &&
      messenger != null &&
      messenger.mounted) {
    final copy = _ReportSheetCopy(isTagalog: result.isTagalog);
    messenger.showSnackBar(
      SnackBar(
        content: Text(copy.sentConfirmation),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

class ReportIssueSheet extends ConsumerStatefulWidget {
  final ReportContext reportContext;
  final ReportCategory? initialCategory;
  final String? initialDescription;

  const ReportIssueSheet({
    super.key,
    required this.reportContext,
    this.initialCategory,
    this.initialDescription,
  });

  @override
  ConsumerState<ReportIssueSheet> createState() => _ReportIssueSheetState();
}

class _ReportIssueSheetState extends ConsumerState<ReportIssueSheet> {
  late ReportCategory _selectedCategory;
  late bool _isTagalog;
  final TextEditingController _descriptionController = TextEditingController();
  String _appVersion = 'unknown';

  @override
  void initState() {
    super.initState();
    _selectedCategory =
        widget.initialCategory ?? widget.reportContext.source.defaultCategory;
    _isTagalog = widget.reportContext.language?.toUpperCase() == 'TL';
    final initialDesc = widget.initialDescription;
    if (initialDesc != null && initialDesc.isNotEmpty) {
      _descriptionController.text = initialDesc;
    }
    _loadAppVersion();
  }

  Future<void> _loadAppVersion() async {
    final version = await ref.read(reportServiceProvider).loadAppVersion();
    if (mounted) {
      setState(() {
        _appVersion = version;
      });
    }
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _handleCopyReport() async {
    final service = ref.read(reportServiceProvider);
    final payload = ReportPayload(
      context: widget.reportContext,
      category: _selectedCategory,
      description: _descriptionController.text.trim(),
      appVersion: _appVersion,
      platform: service.platform,
    );
    await Clipboard.setData(ClipboardData(text: payload.toClipboardText()));
    if (!mounted) return;
    ref.read(reportSubmissionProvider.notifier).markCopied();
  }

  Future<void> _handleSubmit() async {
    final success = await ref
        .read(reportSubmissionProvider.notifier)
        .submit(
          context: widget.reportContext,
          category: _selectedCategory,
          rawDescription: _descriptionController.text,
          appVersion: _appVersion,
        );
    if (success && mounted) {
      Navigator.of(context).pop((submitted: true, isTagalog: _isTagalog));
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = ref.watch(reportServiceProvider);
    final submission = ref.watch(reportSubmissionProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final canSubmit = service.isConfigured && !submission.isSubmitting;
    final isRetry = submission.failure != null;
    final copy = _ReportSheetCopy(isTagalog: _isTagalog);
    final fieldCanvas = _isTagalog ? AppColors.canvasTl : AppColors.canvasEn;

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Container(
                  height: 32,
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ReportLangButton(
                        label: 'English',
                        isSelected: !_isTagalog,
                        onTap: () {
                          if (_isTagalog) {
                            setState(() => _isTagalog = false);
                          }
                        },
                      ),
                      _ReportLangButton(
                        label: 'Tagalog',
                        isSelected: _isTagalog,
                        onTap: () {
                          if (!_isTagalog) {
                            setState(() => _isTagalog = true);
                          }
                        },
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close, color: AppColors.textMuted),
                  tooltip: copy.closeTooltip,
                  onPressed: submission.isSubmitting
                      ? null
                      : () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              copy.title,
              style: const TextStyle(
                fontFamily: 'Space Grotesk',
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                const Icon(
                  Icons.lock_outline,
                  size: 14,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    copy.anonymityNotice,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _ContextSummaryCard(
              reportContext: widget.reportContext,
              isTagalog: _isTagalog,
              fieldCanvas: fieldCanvas,
            ),
            const SizedBox(height: 12),
            Text(
              copy.categoryHeading,
              style: const TextStyle(
                fontFamily: 'Space Grotesk',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: ReportCategory.values.map((category) {
                final isSelected = _selectedCategory == category;
                return ChoiceChip(
                  label: Text(category.labelFor(isTagalog: _isTagalog)),
                  selected: isSelected,
                  selectedColor: AppColors.primary,
                  backgroundColor: fieldCanvas,
                  side: BorderSide(
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.borderStrong,
                  ),
                  checkmarkColor: Colors.white,
                  labelStyle: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected ? Colors.white : AppColors.textPrimary,
                  ),
                  onSelected: submission.isSubmitting
                      ? null
                      : (selected) {
                          if (selected) {
                            setState(() {
                              _selectedCategory = category;
                            });
                          }
                        },
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            Text(
              copy.detailsHeading,
              style: const TextStyle(
                fontFamily: 'Space Grotesk',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _descriptionController,
              enabled: !submission.isSubmitting,
              minLines: 3,
              maxLines: 6,
              maxLength: kReportDescriptionMaxLength,
              maxLengthEnforcement: MaxLengthEnforcement.enforced,
              textCapitalization: TextCapitalization.sentences,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                color: AppColors.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: copy.detailsHint,
                hintStyle: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
                filled: true,
                fillColor: fieldCanvas,
                contentPadding: const EdgeInsets.all(12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                    width: 1.5,
                  ),
                ),
                errorText: copy.validationMessage(submission.validationError),
                errorMaxLines: 2,
              ),
              onChanged: (_) {
                ref
                    .read(reportSubmissionProvider.notifier)
                    .clearValidationError();
              },
            ),
            if (!service.isConfigured) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.accent),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 1),
                      child: Icon(
                        Icons.info_outline,
                        size: 16,
                        color: AppColors.accentText,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        copy.unconfiguredHint,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.accentText,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (submission.failure != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colorScheme.error),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Icon(
                        Icons.error_outline,
                        size: 16,
                        color: colorScheme.error,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        copy.failureMessage(submission.failure!),
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: colorScheme.onErrorContainer,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (submission.copiedToClipboard) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryTint,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.primary),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_outline,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        copy.copiedNotice,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: submission.isSubmitting
                        ? null
                        : _handleCopyReport,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.borderStrong),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    icon: const Icon(Icons.copy_outlined, size: 16),
                    label: Text(
                      copy.copyButton,
                      style: const TextStyle(
                        fontFamily: 'Space Grotesk',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: canSubmit ? _handleSubmit : null,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: AppColors.surfaceSubtle,
                      disabledForegroundColor: AppColors.textMuted,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: submission.isSubmitting
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primary,
                            ),
                          )
                        : Text(
                            isRetry ? copy.retryButton : copy.submitButton,
                            style: const TextStyle(
                              fontFamily: 'Space Grotesk',
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportLangButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _ReportLangButton({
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected ? Colors.white : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _ReportSheetCopy {
  final bool isTagalog;

  const _ReportSheetCopy({required this.isTagalog});

  String get title => isTagalog ? 'Mag-ulat ng Problema' : 'Report an Issue';
  String get closeTooltip => isTagalog ? 'Isara' : 'Close';
  String get anonymityNotice => isTagalog
      ? 'Ang ulat ay ipinapadala nang walang pangalan at walang tugon.'
      : 'Reports are sent anonymously and one-way.';
  String get categoryHeading => isTagalog ? 'KATEGORYA' : 'CATEGORY';
  String get detailsHeading => isTagalog ? 'DETALYE' : 'DETAILS';
  String get detailsHint => isTagalog
      ? 'Ilarawan ang mali sa teksto, chords, problema sa app, o mungkahi…'
      : 'Describe the typo, chord mistake, bug, or suggestion…';
  String get unconfiguredHint => isTagalog
      ? 'Hindi pa naka-configure ang direktang pagpapadala sa build na ito. Maaari mong kopyahin ang detalye sa ibaba.'
      : kUnconfiguredReportHint;
  String get copiedNotice => isTagalog
      ? 'Nakopya ang ulat sa clipboard'
      : 'Report copied to clipboard';
  String get copyButton => isTagalog ? 'Kopyahin' : 'Copy Report';
  String get submitButton => isTagalog ? 'Ipadala' : 'Submit';
  String get retryButton => isTagalog ? 'Subukan Muli' : 'Retry';
  String get sentConfirmation => isTagalog
      ? 'Naipadala na ang ulat. Salamat sa iyong tulong.'
      : 'Anonymous report sent. Thank you for your feedback.';

  String? validationMessage(ReportValidationError? error) {
    if (error == null) return null;
    return switch (error) {
      ReportValidationError.tooShort => isTagalog
          ? 'Maglagay ng kahit $kReportDescriptionMinLength karakter na naglalarawan ng problema.'
          : 'Please enter at least $kReportDescriptionMinLength characters describing the issue.',
      ReportValidationError.tooLong => isTagalog
          ? 'Limitahan ang paglalarawan sa hanggang $kReportDescriptionMaxLength karakter.'
          : 'Please keep your description within $kReportDescriptionMaxLength characters.',
    };
  }

  String failureMessage(ReportFailure failure) {
    if (!isTagalog) return failure.message;
    return switch (failure.kind) {
      ReportFailureKind.unconfigured => unconfiguredHint,
      ReportFailureKind.validation =>
        'Pakisuri ang iyong ulat at subukan muli.',
      ReportFailureKind.unauthorized =>
        'Hindi awtorisado ang pagpapadala ng ulat sa build na ito. Maaari mong kopyahin ang detalye sa ibaba.',
      ReportFailureKind.rateLimited =>
        'Masyadong maraming ulat ang naipadala kamakailan. Maghintay sandali o kopyahin ang ulat.',
      ReportFailureKind.serverError =>
        'Hindi maipadala ang ulat sa ngayon. Subukan muli o kopyahin ang ulat.',
      ReportFailureKind.timeout =>
        'Nag-time out ang koneksyon. Subukan muli o kopyahin ang ulat.',
      ReportFailureKind.network =>
        'Walang koneksyon sa internet. Suriin ang iyong koneksyon at subukan muli, o kopyahin ang ulat.',
    };
  }
}

class _ContextSummaryCard extends StatelessWidget {
  final ReportContext reportContext;
  final bool isTagalog;
  final Color fieldCanvas;

  const _ContextSummaryCard({
    required this.reportContext,
    required this.isTagalog,
    required this.fieldCanvas,
  });

  @override
  Widget build(BuildContext context) {
    final String displayLabel =
        reportContext.source == ReportSource.general && isTagalog
        ? 'Pangkalahatan / Buong App'
        : reportContext.label;

    final String? subtitle;
    if (reportContext.source == ReportSource.hymn &&
        reportContext.soundingKey != null &&
        reportContext.originalKey != null) {
      subtitle =
          'Key: ${reportContext.soundingKey} (Original ${reportContext.originalKey}) · Capo ${reportContext.capo ?? 0}';
    } else if (reportContext.source == ReportSource.reading &&
        reportContext.scriptureReference != null &&
        reportContext.scriptureReference!.isNotEmpty) {
      subtitle = reportContext.scriptureReference;
    } else {
      subtitle = null;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: fieldCanvas,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.flag_outlined,
              size: 16,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayLabel,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
