import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/report_models.dart';
import '../services/report_service.dart';

final reportServiceProvider = Provider<ReportService>((ref) {
  final service = ReportService();
  ref.onDispose(service.dispose);
  return service;
});

enum ReportValidationError { tooShort, tooLong }

class ReportSubmissionState {
  final bool isSubmitting;
  final ReportValidationError? validationError;
  final ReportFailure? failure;
  final bool copiedToClipboard;

  const ReportSubmissionState({
    this.isSubmitting = false,
    this.validationError,
    this.failure,
    this.copiedToClipboard = false,
  });

  ReportSubmissionState copyWith({
    bool? isSubmitting,
    ReportValidationError? validationError,
    bool clearValidationError = false,
    ReportFailure? failure,
    bool clearFailure = false,
    bool? copiedToClipboard,
  }) {
    return ReportSubmissionState(
      isSubmitting: isSubmitting ?? this.isSubmitting,
      validationError: clearValidationError
          ? null
          : (validationError ?? this.validationError),
      failure: clearFailure ? null : (failure ?? this.failure),
      copiedToClipboard: copiedToClipboard ?? this.copiedToClipboard,
    );
  }
}

class ReportSubmissionNotifier extends Notifier<ReportSubmissionState> {
  @override
  ReportSubmissionState build() => const ReportSubmissionState();

  void clearValidationError() {
    if (state.validationError != null) {
      state = state.copyWith(clearValidationError: true);
    }
  }

  void markCopied() {
    state = state.copyWith(copiedToClipboard: true);
  }

  Future<bool> submit({
    required ReportContext context,
    required ReportCategory category,
    required String rawDescription,
    required String appVersion,
  }) async {
    if (state.isSubmitting) return false;

    final service = ref.read(reportServiceProvider);
    if (!service.isConfigured) {
      return false;
    }

    final trimmed = rawDescription.trim();
    if (trimmed.length < kReportDescriptionMinLength) {
      state = state.copyWith(
        validationError: ReportValidationError.tooShort,
        clearFailure: true,
      );
      return false;
    }

    if (trimmed.length > kReportDescriptionMaxLength) {
      state = state.copyWith(
        validationError: ReportValidationError.tooLong,
        clearFailure: true,
      );
      return false;
    }

    state = state.copyWith(
      isSubmitting: true,
      clearValidationError: true,
      clearFailure: true,
      copiedToClipboard: false,
    );

    final payload = ReportPayload(
      context: context,
      category: category,
      description: trimmed,
      appVersion: appVersion,
      platform: service.platform,
    );

    final result = await service.submitReport(payload);
    if (!ref.mounted) return false;

    switch (result) {
      case ReportSuccess():
        state = state.copyWith(isSubmitting: false, clearFailure: true);
        return true;
      case ReportFailure():
        state = state.copyWith(isSubmitting: false, failure: result);
        return false;
    }
  }
}

final reportSubmissionProvider =
    NotifierProvider.autoDispose<
      ReportSubmissionNotifier,
      ReportSubmissionState
    >(ReportSubmissionNotifier.new);
