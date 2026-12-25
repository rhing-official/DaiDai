import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../theme/gekiga/gekiga_theme.dart';
import '../../l10n/unread_reminder_strings.dart';
import '../../models/unread_reminder_settings.dart';
import '../../providers/unread_reminder_provider.dart';
import '../../providers/repository_providers.dart';
import '../../widgets/app_dropdown.dart';
import '../../widgets/app_time_picker.dart';
import '../../widgets/toggles/app_switch.dart';

/// 通知を拒む時間帯を、初めてオンにした時の既定（23:00から7:00）。
const kUnreadReminderDefaultQuietStartMin = 23 * 60;
const kUnreadReminderDefaultQuietEndMin = 7 * 60;

String formatMinuteOfDay(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
    '${(minutes % 60).toString().padLeft(2, '0')}';

/// 設定>通知の「未読の再通知」（2026-12-22）。再通知までの時間と、再通知を拒む時間帯を、
/// 分単位で設定する。保存の度に、端末の時差も一緒に書く（サーバーが、時間帯をその時差で見る）。
/// プッシュ通知がオフの間は、設定を無効にして、理由を添える。
class UnreadReminderSection extends ConsumerWidget {
  const UnreadReminderSection({
    required this.userId,
    required this.pushEnabled,
    super.key,
  });

  final String userId;
  final bool pushEnabled;

  Future<void> _save(WidgetRef ref, UnreadReminderSettings next) {
    return ref
        .read(unreadReminderRepositoryProvider)
        .save(
          userId,
          next.copyWith(
            utcOffsetMinutes: DateTime.now().timeZoneOffset.inMinutes,
          ),
        );
  }

  Future<void> _pickTime(
    BuildContext context,
    WidgetRef ref,
    UnreadReminderSettings current, {
    required bool start,
  }) async {
    final minutes =
        (start ? current.quietStartMin : current.quietEndMin) ??
        (start
            ? kUnreadReminderDefaultQuietStartMin
            : kUnreadReminderDefaultQuietEndMin);
    final picked = await pickTimeOfDay(
      context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
    );
    if (picked == null) return;
    final value = picked.hour * 60 + picked.minute;
    await _save(
      ref,
      start
          ? current.copyWith(quietStartMin: value)
          : current.copyWith(quietEndMin: value),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(unreadReminderStringsProvider);
    final settings =
        ref.watch(unreadReminderSettingsProvider(userId)).value ??
        UnreadReminderSettings.off;
    final quietOn = settings.hasQuietWindow;
    final startMin =
        settings.quietStartMin ?? kUnreadReminderDefaultQuietStartMin;
    final endMin = settings.quietEndMin ?? kUnreadReminderDefaultQuietEndMin;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppDropdown<int>(
          label: s.hoursLabel,
          enabled: pushEnabled,
          value: settings.hours,
          items: [
            AppDropdownItem(value: 0, label: s.hoursOff),
            for (var h = 1; h <= UnreadReminderSettings.maxHours; h++)
              AppDropdownItem(value: h, label: s.hoursOption(h)),
          ],
          onChanged: (h) => _save(ref, settings.copyWith(hours: h)),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 4),
          child: Text(
            pushEnabled ? s.hoursHint : s.needsPush,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: gekigaBackgroundInk(context),
            ),
          ),
        ),
        if (settings.enabled) ...[
          AppSwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: quietOn,
            title: Text(s.quietTitle),
            subtitle: Text(s.quietSubtitle),
            onChanged: pushEnabled
                ? (on) => _save(
                    ref,
                    on
                        ? settings.copyWith(
                            quietStartMin: startMin,
                            quietEndMin: endMin,
                          )
                        : settings.copyWith(clearQuietWindow: true),
                  )
                : null,
          ),
          if (quietOn)
            Row(
              children: [
                _TimeButton(
                  label: s.quietStart,
                  minutes: startMin,
                  onTap: () => _pickTime(context, ref, settings, start: true),
                ),
                const SizedBox(width: 16),
                _TimeButton(
                  label: s.quietEnd,
                  minutes: endMin,
                  onTap: () => _pickTime(context, ref, settings, start: false),
                ),
              ],
            ),
        ],
      ],
    );
  }
}

class _TimeButton extends StatelessWidget {
  const _TimeButton({
    required this.label,
    required this.minutes,
    required this.onTap,
  });

  final String label;
  final int minutes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      child: Text(
        '$label  ${formatMinuteOfDay(minutes)}',
        style: Theme.of(context).textTheme.titleMedium,
      ),
    );
  }
}
