import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization.dart';
import '../../app/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/wide.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final items = [
      (Icons.timer_outlined, l.focusTimer, l.focusTimerHint, '/timer'),
      (Icons.replay_circle_filled_outlined, l.revisionCenter, l.revisionCenterHint, '/revision'),
      (Icons.home_work_outlined, l.lifeOrganizer, l.lifeOrganizerHint, '/life'),
      (Icons.alarm_rounded, l.reminders, l.remindersHint, '/reminders'),
      (Icons.calendar_month_outlined, l.calendar, l.calendarHint, '/schedule'),
      (Icons.file_download_outlined, l.importSchedule, l.importScheduleHint, '/import-schedule'),
      (Icons.event_busy_outlined, l.commitments, l.commitmentsHint, '/commitments'),
      (Icons.auto_awesome_motion_rounded, l.makePlan, l.makePlanHint, '/plan'),
      (Icons.palette_outlined, l.personalise, l.personaliseHint, '/personalise'),
      (Icons.tune_rounded, l.settings, l.settingsHint, '/settings'),
      (Icons.cloud_outlined, l.account, l.accountHint, '/account'),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(l.more)),
      body: ListView(padding: context.page(16, 16, max: columnsWidth), children: [
        CardColumns([
          for (final (icon, title, hint, path) in items)
            SoftCard(
            onTap: () => path == '/schedule' ? context.go(path) : context.push(path),
            child: Row(children: [
              Icon(icon, color: context.colors.primary),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: context.text.titleSmall),
                  Text(hint,
                      style: context.text.bodyMedium
                          ?.copyWith(color: context.colors.onSurfaceVariant)),
                ]),
              ),
              const Icon(Icons.chevron_right_rounded),
            ]),
          ),
        ]),
      ]),
    );
  }
}
