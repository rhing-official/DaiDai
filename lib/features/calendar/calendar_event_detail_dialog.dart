import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../l10n/strings.dart';
import '../../models/app_ui_style.dart';
import '../../models/app_user.dart';
import '../../models/calendar_event.dart';
import '../../models/calendar_event_rsvp.dart';
import '../../models/calendar_event_sync.dart';
import '../../providers/app_locale_provider.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../providers/repository_providers.dart';
import '../../providers/user_providers.dart';
import '../../services/calendar_rsvp_sync.dart';
import '../../services/google_calendar_auth_service.dart';
import '../../services/google_calendar_sync_service.dart';
import '../../utils/auto_dismiss_banner.dart';
import '../../widgets/destructive_label.dart';
import '../../widgets/glass/glass_dialog.dart';
import 'calendar_chip.dart';
import 'calendar_event_form_dialog.dart';
import '../../widgets/dialog_keyboard_shortcuts.dart';
import '../../widgets/app_dialog.dart';
import '../../widgets/app_text_context_menu.dart';

/// 予定の詳細・出欠回答ダイアログ（2026-09-02追加）。予定タップ時の唯一の
/// 導線（`calendar_pane_view.dart`の`_DayEventCard.onTap`）。予定の内容編集
/// は行わない（`calendar_event_form_dialog.dart`は作成専用）。削除のみ
/// 作成者に限り、末尾のアクションから行える。
Future<void> showCalendarEventDetailDialog(
  BuildContext context, {
  required bool isDm,
  required String conversationId,
  required String roomId,
  required CalendarEvent event,
  required AppUser currentUser,
}) {
  return showAppDialog<void>(
    context: context,
    builder: (_) => _CalendarEventDetailDialog(
      isDm: isDm,
      conversationId: conversationId,
      roomId: roomId,
      event: event,
      currentUser: currentUser,
    ),
  );
}

typedef _ParticipantsData = ({
  List<String> participantIds,
  Map<String, AppUser> usersById,
});

class _CalendarEventDetailDialog extends ConsumerStatefulWidget {
  const _CalendarEventDetailDialog({
    required this.isDm,
    required this.conversationId,
    required this.roomId,
    required this.event,
    required this.currentUser,
  });

  final bool isDm;
  final String conversationId;
  final String roomId;
  final CalendarEvent event;
  final AppUser currentUser;

  @override
  ConsumerState<_CalendarEventDetailDialog> createState() =>
      _CalendarEventDetailDialogState();
}

class _CalendarEventDetailDialogState
    extends ConsumerState<_CalendarEventDetailDialog> {
  late final List<DateTime> _days = calendarEventDates(widget.event);
  late DateTime _selectedDay = _days.first;
  final _noteController = TextEditingController();

  /// 自分の各日の出欠選択（'yyyy-MM-dd' -> 状態。日ごと確認を行わない予定
  /// では[calendarRsvpSingleKey]の1件のみ）。既存の回答があれば初回の
  /// stream受信時に反映する（[_initializedFromExisting]で1回のみ）。
  final Map<String, CalendarRsvpStatus> _myDayStatuses = {};
  bool _initializedFromExisting = false;
  bool _saving = false;

  /// 複数日にまたがる予定で、日毎に出欠を確認するか
  /// （[CalendarEvent.rsvpEnabled]がfalseなら出欠確認自体を行わない、
  /// 2026-09-02追加）。
  bool get _perDayEnabled =>
      widget.event.rsvpEnabled && widget.event.rsvpPerDay;

  /// 出欠状況表示・自分の回答で現在対象にしている日のキー。日ごと確認を
  /// 行わない予定では常に[calendarRsvpSingleKey]。
  String get _currentDayKey => _perDayEnabled
      ? calendarEventDayKey(_selectedDay)
      : calendarRsvpSingleKey;

  late final Stream<List<CalendarEventRsvp>> _rsvpsStream = ref
      .read(calendarEventRepositoryProvider)
      .watchRsvps(
        isDm: widget.isDm,
        conversationId: widget.conversationId,
        roomId: widget.roomId,
        eventId: widget.event.eventId,
      );

  /// 自分のGoogleカレンダー同期状態（参加して同期した予定にだけ存在する、
  /// 2026-10-04追加）。
  late final Stream<CalendarEventSync?> _mySyncStream = ref
      .read(calendarEventRepositoryProvider)
      .watchSyncState(
        isDm: widget.isDm,
        conversationId: widget.conversationId,
        roomId: widget.roomId,
        eventId: widget.event.eventId,
        uid: widget.currentUser.userId,
      );

  late final Future<_ParticipantsData> _participantsFuture =
      _loadParticipants();

  Future<_ParticipantsData> _loadParticipants() async {
    final ids = await ref
        .read(calendarEventRepositoryProvider)
        .participantIds(
          isDm: widget.isDm,
          conversationId: widget.conversationId,
          roomId: widget.roomId,
        );
    final users = await ref.read(userRepositoryProvider).getUsersByIds(ids);
    return (
      participantIds: ids,
      usersById: {for (final user in users) user.userId: user},
    );
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _initFromExisting(List<CalendarEventRsvp> rsvps) {
    if (_initializedFromExisting) return;
    _initializedFromExisting = true;
    for (final rsvp in rsvps) {
      if (rsvp.userId != widget.currentUser.userId) continue;
      _myDayStatuses.addAll(rsvp.dayStatuses);
      _noteController.text = rsvp.note ?? '';
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final note = _noteController.text.trim();
      final uid = widget.currentUser.userId;
      final user =
          ref.read(watchedUserProvider(uid)).asData?.value ??
          widget.currentUser;
      final calendarId = user.googleCalendarId;
      final linked =
          user.googleCalendarSyncEnabled == true && calendarId != null;
      // 出欠の保存は、Googleの連携に左右されない（先に保存する、2026-11-15）。
      // 以前は連携済みの人の保存のたびにGoogleの同意・ログイン画面を出していた。
      final dayStatuses = Map.of(_myDayStatuses);
      await ref
          .read(calendarEventRepositoryProvider)
          .setRsvp(
            isDm: widget.isDm,
            conversationId: widget.conversationId,
            roomId: widget.roomId,
            eventId: widget.event.eventId,
            userId: uid,
            dayStatuses: _myDayStatuses,
            note: note.isEmpty ? null : note,
          );
      if (!linked) return;
      // 連携済みの人だけ、画面を出さずにトークンを取れた時に自動で同期する。取れない時
      // （Webのリロード後・失効後など）は同期せず、バナーの「反映する」を押した時にだけ
      // 同意画面を出す。
      String? token;
      try {
        token = await GoogleCalendarAuthService().getAccessTokenSilently();
      } catch (e) {
        debugPrint('[calendarRsvpSync] silent token failed: $e');
      }
      if (token != null) {
        await _syncToGoogle(token, calendarId, dayStatuses);
      } else if (mounted) {
        final strings = ref.read(appStringsProvider);
        showAutoDismissBanner(
          context,
          message: strings.calendarGoogleNotSynced,
          actions: [
            TextButton(
              onPressed: () {
                dismissAutoDismissBanner();
                _syncWithConsent(calendarId, dayStatuses);
              },
              child: Text(strings.calendarGoogleSyncNow),
            ),
          ],
        );
      }
    } catch (e) {
      // 例外を握りつぶすと保存が失敗しても何も起きたように見えず、ユーザーが
      // 気づけない（calendar_event_form_dialog.dartの_save()と同じ教訓、
      // 2026-09-04発覚）。
      if (mounted) {
        showAutoDismissBanner(context, message: '$e');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// 自分のGoogleカレンダーへ同期する（参加/遅刻なら追加・更新、そうでなくなったら削除）。
  /// 同期の失敗は出欠の保存自体を巻き戻さず、エラー表示のみ行う。
  Future<void> _syncToGoogle(
    String token,
    String calendarId,
    Map<String, CalendarRsvpStatus> dayStatuses,
  ) async {
    try {
      await CalendarRsvpSync(
        repository: ref.read(calendarEventRepositoryProvider),
        syncService: GoogleCalendarSyncService(),
      ).syncOnRsvp(
        isDm: widget.isDm,
        conversationId: widget.conversationId,
        roomId: widget.roomId,
        event: widget.event,
        uid: widget.currentUser.userId,
        calendarId: calendarId,
        accessToken: token,
        dayStatuses: dayStatuses,
      );
    } catch (e) {
      if (mounted) showAutoDismissBanner(context, message: '$e');
    }
  }

  /// バナーの「反映する」（ユーザー操作）から、同意画面を出して同期する。
  Future<void> _syncWithConsent(
    String calendarId,
    Map<String, CalendarRsvpStatus> dayStatuses,
  ) async {
    try {
      final token = await GoogleCalendarAuthService().requestConsent();
      if (token == null) return;
      await _syncToGoogle(token, calendarId, dayStatuses);
    } catch (e) {
      if (mounted) showAutoDismissBanner(context, message: '$e');
    }
  }

  /// 予定を編集する（回答者0人の間だけ作成者に限り呼べる、2026-09-04追加、
  /// `showCalendarEventFormDialog`参照）。編集ダイアログはこの詳細ダイアログ
  /// の上に重ねて開き、保存されたら（表示中の[widget.event]が古くなる為）
  /// この詳細ダイアログごと閉じる。キャンセル時はこの詳細ダイアログを
  /// 開いたままにする。
  Future<void> _openEditForm() async {
    final result = await showCalendarEventFormDialog(
      context,
      isDm: widget.isDm,
      conversationId: widget.conversationId,
      roomId: widget.roomId,
      currentUserId: widget.currentUser.userId,
      currentUserRhingSeed: widget.currentUser.rhingSeed,
      existingEvent: widget.event,
    );
    if (result != null && mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final strings = ref.read(appStringsProvider);
    final isGlass = ref.read(appUiStyleProvider) == AppUiStyle.glass;
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (context) {
        final title = Text(strings.calendarDeleteConfirmTitle);
        final content = Text(strings.calendarDeleteConfirmMessage);
        final actions = [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            child: Text(strings.delete),
          ),
        ];
        return isGlass
            ? GlassAlertDialog(title: title, content: content, actions: actions)
            : KeyboardAlertDialog(
                title: title,
                content: content,
                actions: actions,
              );
      },
    );
    if (confirmed != true || !mounted) return;
    await ref
        .read(calendarEventRepositoryProvider)
        .deleteEvent(
          isDm: widget.isDm,
          conversationId: widget.conversationId,
          roomId: widget.roomId,
          eventId: widget.event.eventId,
        );
    if (mounted) Navigator.of(context).pop();
  }

  String _statusLabel(Strings strings, CalendarRsvpStatus status) {
    switch (status) {
      case CalendarRsvpStatus.attending:
        return strings.calendarRsvpStatusAttending;
      case CalendarRsvpStatus.notAttending:
        return strings.calendarRsvpStatusNotAttending;
      case CalendarRsvpStatus.late_:
        return strings.calendarRsvpStatusLate;
      case CalendarRsvpStatus.undecided:
        return strings.calendarRsvpStatusUndecided;
    }
  }

  IconData _statusIcon(CalendarRsvpStatus status) {
    switch (status) {
      case CalendarRsvpStatus.attending:
        return Icons.check;
      case CalendarRsvpStatus.notAttending:
        return Icons.close;
      case CalendarRsvpStatus.late_:
        return Icons.schedule;
      case CalendarRsvpStatus.undecided:
        return Icons.help_outline;
    }
  }

  String _eventTimeRangeLabel(Strings strings, String localeCode) {
    final event = widget.event;
    final dateFormat = event.isAllDay
        ? DateFormat.yMMMd(localeCode)
        : DateFormat.yMMMd(localeCode).add_Hm();
    final start = dateFormat.format(event.startAt.toDate());
    if (event.endAt == null) return start;
    final end = dateFormat.format(event.endAt!.toDate());
    return '$start - $end';
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final localeCode = ref.watch(appLocaleProvider).languageCode;
    final isGlass = ref.watch(appUiStyleProvider) == AppUiStyle.glass;
    final event = widget.event;
    final isCreator = widget.currentUser.userId == event.createdBy;
    final dayLabelFormat = DateFormat.Md(localeCode);

    final canEdit = isCreator && event.rsvpCount == 0;
    final deadline = event.rsvpDeadline?.toDate();
    final deadlinePassed = deadline != null && DateTime.now().isAfter(deadline);
    final deadlineFormat = DateFormat.yMMMd(localeCode).add_Hm();
    final title = Row(
      children: [
        Expanded(
          child: Text(
            event.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (canEdit)
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: '',
            onPressed: _openEditForm,
          ),
      ],
    );

    final content = SizedBox(
      width: 460,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_eventTimeRangeLabel(strings, localeCode)),
            if (event.location != null && event.location!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(event.location!),
              ),
            if (event.description != null && event.description!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(event.description!),
              ),
            if (event.rsvpEnabled) ...[
              const Divider(height: 24),
              Text(
                strings.calendarRsvpSectionTitle,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '${strings.calendarRsvpDeadlineLabel}: '
                  '${deadline != null ? deadlineFormat.format(deadline) : strings.calendarRsvpDeadlineNoneLabel}'
                  '${deadlinePassed ? strings.calendarRsvpDeadlinePassedLabel : ''}',
                  style: TextStyle(
                    color: deadlinePassed
                        ? Theme.of(context).colorScheme.error
                        : null,
                  ),
                ),
              ),
              if (_perDayEnabled) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final day in _days)
                      calendarChoiceChip(
                        context,
                        label: dayLabelFormat.format(day),
                        selected: _isSameDay(day, _selectedDay),
                        onSelected: (_) => setState(() => _selectedDay = day),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              FutureBuilder<_ParticipantsData>(
                future: _participantsFuture,
                builder: (context, participantsSnapshot) {
                  final participants = participantsSnapshot.data;
                  if (participants == null) {
                    return const SizedBox.shrink();
                  }
                  return StreamBuilder<List<CalendarEventRsvp>>(
                    stream: _rsvpsStream,
                    builder: (context, rsvpSnapshot) {
                      final rsvps =
                          rsvpSnapshot.data ?? const <CalendarEventRsvp>[];
                      _initFromExisting(rsvps);
                      final dayKey = _currentDayKey;
                      final byStatus = <CalendarRsvpStatus, List<AppUser>>{
                        for (final status in CalendarRsvpStatus.values)
                          status: [],
                      };
                      final responded = <String>{};
                      for (final rsvp in rsvps) {
                        final status = rsvp.dayStatuses[dayKey];
                        final user = participants.usersById[rsvp.userId];
                        if (status == null || user == null) continue;
                        byStatus[status]!.add(user);
                        responded.add(rsvp.userId);
                      }
                      final noResponse = [
                        for (final id in participants.participantIds)
                          if (!responded.contains(id))
                            ?participants.usersById[id],
                      ];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final status in CalendarRsvpStatus.values)
                            CalendarResponseGroup(
                              label: _statusLabel(strings, status),
                              users: byStatus[status]!,
                              conversationId: widget.conversationId,
                            ),
                          CalendarResponseGroup(
                            label: strings.calendarRsvpStatusNoResponse,
                            users: noResponse,
                            conversationId: widget.conversationId,
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
              const Divider(height: 24),
              Text(
                strings.calendarRsvpMySectionTitle,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              if (deadlinePassed)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    strings.calendarRsvpDeadlinePassedNotice,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              if (_perDayEnabled)
                for (final day in _days)
                  _MyDayStatusRow(
                    label: dayLabelFormat.format(day),
                    showLabel: true,
                    selected: _myDayStatuses[calendarEventDayKey(day)],
                    disabled: deadlinePassed,
                    onChanged: (status) => setState(() {
                      final key = calendarEventDayKey(day);
                      if (status == null) {
                        _myDayStatuses.remove(key);
                      } else {
                        _myDayStatuses[key] = status;
                      }
                    }),
                    statusLabel: (status) => _statusLabel(strings, status),
                    statusIcon: _statusIcon,
                  )
              else
                _MyDayStatusRow(
                  label: '',
                  showLabel: false,
                  selected: _myDayStatuses[calendarRsvpSingleKey],
                  disabled: deadlinePassed,
                  onChanged: (status) => setState(() {
                    if (status == null) {
                      _myDayStatuses.remove(calendarRsvpSingleKey);
                    } else {
                      _myDayStatuses[calendarRsvpSingleKey] = status;
                    }
                  }),
                  statusLabel: (status) => _statusLabel(strings, status),
                  statusIcon: _statusIcon,
                ),
              const SizedBox(height: 8),
              TextField(
                contextMenuBuilder: appTextContextMenu,
                controller: _noteController,
                enabled: !deadlinePassed,
                minLines: 3,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: strings.calendarRsvpNoteFieldHint,
                ),
              ),
              StreamBuilder<CalendarEventSync?>(
                stream: _mySyncStream,
                builder: (context, snapshot) {
                  final label = switch (snapshot.data?.status) {
                    CalendarSyncStatus.synced =>
                      strings.calendarSyncStatusSyncedLabel,
                    CalendarSyncStatus.failed =>
                      strings.calendarSyncStatusFailedLabel,
                    CalendarSyncStatus.pending || CalendarSyncStatus.syncing =>
                      strings.calendarSyncStatusPendingLabel,
                    _ => null,
                  };
                  if (label == null) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );

    final actions = [
      if (isCreator)
        TextButton(
          onPressed: _saving ? null : _delete,
          child: IntrinsicWidth(
            child: DestructiveLabel(strings.calendarDeleteAction),
          ),
        ),
      if (event.rsvpEnabled)
        FilledButton(
          onPressed: (_saving || deadlinePassed) ? null : _save,
          child: Text(strings.calendarRsvpSaveButton),
        ),
    ];

    final dialog = isGlass
        ? GlassAlertDialog(title: title, content: content, actions: actions)
        : KeyboardAlertDialog(title: title, content: content, actions: actions);
    // アプリ全体のdialogTheme.constraints（確認ダイアログの横長対策、
    // maxWidth: 400）だと1日あたり4つの出欠チップが1行に収まらない為、
    // このダイアログだけ広げる。ガラススタイル用のbackgroundColor/elevation/
    // surfaceTintColor（透明化設定）を失わないよう、DialogThemeDataを
    // 作り直さず現在のdialogThemeをcopyWithしてconstraintsだけ差し替える
    // （2026-09-04追加）。
    final ambientTheme = Theme.of(context);
    return Theme(
      data: ambientTheme.copyWith(
        dialogTheme: ambientTheme.dialogTheme.copyWith(
          constraints: const BoxConstraints(maxWidth: 560),
        ),
      ),
      child: dialog,
    );
  }
}

bool _isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// 「自分の回答」1行分（日ごと確認ありなら日付ラベル付き、無ければ
/// ラベル無しで1行だけ、2026-09-02追加）。
class _MyDayStatusRow extends StatelessWidget {
  const _MyDayStatusRow({
    required this.label,
    required this.showLabel,
    required this.selected,
    required this.onChanged,
    required this.statusLabel,
    required this.statusIcon,
    this.disabled = false,
  });

  final String label;
  final bool showLabel;
  final CalendarRsvpStatus? selected;
  final ValueChanged<CalendarRsvpStatus?> onChanged;
  final String Function(CalendarRsvpStatus) statusLabel;
  final IconData Function(CalendarRsvpStatus) statusIcon;

  /// 回答期限を過ぎた予定では回答・回答変更が出来ない為、チップを操作
  /// 不能にする（2026-09-04追加、実効的な強制はfirestore.rules側）。
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          if (showLabel) SizedBox(width: 64, child: Text(label)),
          Expanded(
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final status in CalendarRsvpStatus.values)
                  calendarChoiceChip(
                    context,
                    label: statusLabel(status),
                    icon: statusIcon(status),
                    selected: selected == status,
                    onSelected: disabled
                        ? null
                        : (isSelected) => onChanged(isSelected ? status : null),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
