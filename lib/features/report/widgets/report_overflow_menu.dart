import 'package:flutter/material.dart';
import 'package:presby_hymns/core/theme/app_colors.dart';

import '../models/report_models.dart';
import 'report_issue_sheet.dart';

class ReportOverflowMenu extends StatelessWidget {
  final ReportContext reportContext;

  const ReportOverflowMenu({super.key, required this.reportContext});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert, color: AppColors.primary),
      onSelected: (value) {
        if (value == 'report') {
          showReportIssueSheet(context, reportContext: reportContext);
        }
      },
      itemBuilder: (context) => const [
        PopupMenuItem<String>(
          value: 'report',
          child: Row(
            children: [
              Icon(Icons.flag_outlined, size: 18, color: AppColors.primary),
              SizedBox(width: 8),
              Text('Report a problem', style: TextStyle(fontSize: 14)),
            ],
          ),
        ),
      ],
    );
  }
}
