import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

import '../models/report_models.dart';

const String kDefaultReportEndpoint = String.fromEnvironment(
  'REPORT_ENDPOINT',
  defaultValue: '',
);

const String kDefaultReportClientKey = String.fromEnvironment(
  'REPORT_CLIENT_KEY',
  defaultValue: '',
);

const String kUnconfiguredReportHint =
    'Direct submission is not configured in this build. You can copy the report details below.';

typedef AppVersionLoader = Future<String> Function();

class ReportService {
  final String _rawEndpoint;
  final String _clientKey;
  final http.Client _client;
  final bool _ownsClient;
  final Duration timeout;
  final AppVersionLoader? appVersionLoader;
  final String? platformOverride;

  ReportService({
    String endpoint = kDefaultReportEndpoint,
    String clientKey = kDefaultReportClientKey,
    http.Client? client,
    this.timeout = const Duration(seconds: 15),
    this.appVersionLoader,
    this.platformOverride,
  }) : _rawEndpoint = endpoint.trim(),
       _clientKey = clientKey.trim(),
       _client = client ?? http.Client(),
       _ownsClient = client == null;

  Uri? get endpointUri {
    if (_rawEndpoint.isEmpty) return null;
    final parsed = Uri.tryParse(_rawEndpoint);
    if (parsed == null) return null;
    if ((parsed.scheme != 'http' && parsed.scheme != 'https') ||
        parsed.host.isEmpty) {
      return null;
    }
    return parsed;
  }

  bool get isConfigured => endpointUri != null;

  String get platform {
    final override = platformOverride;
    if (override != null && override.trim().isNotEmpty) {
      return override.trim().toLowerCase();
    }
    if (kIsWeb) return 'web';
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'android',
      TargetPlatform.iOS => 'ios',
      TargetPlatform.macOS => 'macos',
      TargetPlatform.windows => 'windows',
      TargetPlatform.linux => 'linux',
      TargetPlatform.fuchsia => 'unknown',
    };
  }

  Future<String> loadAppVersion() async {
    final loader = appVersionLoader;
    if (loader != null) {
      try {
        final loaded = (await loader()).trim();
        if (loaded.isNotEmpty) {
          return loaded.length <= 64 ? loaded : loaded.substring(0, 64);
        }
      } catch (_) {
        return 'unknown';
      }
    }

    try {
      final info = await PackageInfo.fromPlatform();
      final version = info.version.trim();
      final build = info.buildNumber.trim();
      if (version.isEmpty) return 'unknown';
      final combined = build.isEmpty ? version : '$version+$build';
      return combined.length <= 64 ? combined : combined.substring(0, 64);
    } catch (_) {
      return 'unknown';
    }
  }

  Future<ReportResult> submitReport(ReportPayload payload) async {
    final uri = endpointUri;
    if (uri == null) {
      return const ReportFailure(
        kind: ReportFailureKind.unconfigured,
        message: kUnconfiguredReportHint,
      );
    }

    final headers = <String, String>{
      'Content-Type': 'application/json; charset=utf-8',
      'Accept': 'application/json',
      if (_clientKey.isNotEmpty) 'X-Report-Key': _clientKey,
    };

    try {
      final response = await _client
          .post(uri, headers: headers, body: jsonEncode(payload.toJson()))
          .timeout(timeout);

      return _mapResponse(response);
    } on TimeoutException {
      return const ReportFailure(
        kind: ReportFailureKind.timeout,
        message:
            'The request timed out. Please check your connection and try again, or copy the report.',
      );
    } on http.ClientException {
      return const ReportFailure(
        kind: ReportFailureKind.network,
        message:
            'Unable to reach the reporting service. Check your internet connection and retry, or copy the report.',
      );
    } catch (_) {
      return const ReportFailure(
        kind: ReportFailureKind.network,
        message:
            'Unable to send the report right now. Please try again or copy the report.',
      );
    }
  }

  ReportResult _mapResponse(http.Response response) {
    final statusCode = response.statusCode;

    if (statusCode == 200 || statusCode == 201 || statusCode == 202) {
      if (response.body.trim().isNotEmpty) {
        try {
          final decoded = jsonDecode(response.body);
          if (decoded is Map<String, dynamic> && decoded['ok'] == false) {
            return ReportFailure(
              kind: ReportFailureKind.serverError,
              statusCode: statusCode,
              message:
                  'Could not send the report right now. Please try again or copy the report.',
            );
          }
        } catch (_) {
          // Accept 2xx responses even if upstream proxy returned non-JSON text.
        }
      }
      return const ReportSuccess();
    }

    if (statusCode == 400 || statusCode == 413) {
      return ReportFailure(
        kind: ReportFailureKind.validation,
        statusCode: statusCode,
        message: statusCode == 413
            ? 'Your report is too large to send. Please shorten the details and try again.'
            : 'Please check your report details (5–2000 characters) and try again.',
      );
    }

    if (statusCode == 401 || statusCode == 403) {
      return ReportFailure(
        kind: ReportFailureKind.unauthorized,
        statusCode: statusCode,
        message:
            'Direct submission could not be verified in this build. Please use Copy Report below.',
      );
    }

    if (statusCode == 429) {
      return const ReportFailure(
        kind: ReportFailureKind.rateLimited,
        statusCode: 429,
        message:
            'Too many reports were sent recently. Please wait a moment before retrying, or copy the report.',
      );
    }

    return ReportFailure(
      kind: ReportFailureKind.serverError,
      statusCode: statusCode,
      message:
          'The reporting service is temporarily unavailable. Please retry in a moment or copy the report.',
    );
  }

  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
  }
}
