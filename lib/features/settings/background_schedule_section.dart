import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/background_schedule_strings.dart';
import '../../providers/background_schedule_provider.dart';
import '../../providers/kiwami_providers.dart';
import '../../providers/repository_providers.dart';
import '../../utils/auto_dismiss_banner.dart';
import '../../utils/color_hex.dart';
import '../../widgets/app_time_picker.dart';
import '../../widgets/color_code_field.dart';
import '../../widgets/toggles/app_switch.dart';
import 'background_preset_dialog.dart';
import '../../theme/slant/slant_theme.dart';

String _time(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

String _hex(Color c) =>
    (c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase();

/// 設定>外観の「背景色の時間割」（2026-12-05）。スイッチと、時刻と色の項目の一覧。
class BackgroundScheduleSection extends ConsumerWidget {
  const BackgroundScheduleSection({super.key});

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final s = ref.read(backgroundScheduleStringsProvider);
    final schedule = ref.read(backgroundScheduleProvider);
    if (schedule.entries.length >= kMaxBackgroundScheduleEntries) {
      showAutoDismissBanner(context, message: s.limitReached);
      return;
    }
    final picked = await pickTimeOfDay(
      context,
      initialTime: const TimeOfDay(hour: 6, minute: 0),
    );
    if (picked == null) return;
    if (!context.mounted) return;
    // 時刻の後に、プリセットから色を選ぶ。決めなければ、項目は足さない。
    final uid = ref.read(authStateProvider).value?.uid;
    final color = await showBackgroundPresetDialog(
      context,
      allowCustom: uid != null && ref.read(isKiwamiProvider(uid)),
      current: schedule.entries.isEmpty
          ? const Color(0xFFFFFFFF)
          : const Color(0xFF23232B),
    );
    if (color == null) return;
    await ref
        .read(backgroundScheduleProvider.notifier)
        .addEntry(
          BackgroundScheduleEntry(
            picked.hour * 60 + picked.minute,
            color.withAlpha(0xFF),
          ),
        );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(backgroundScheduleStringsProvider);
    final schedule = ref.watch(backgroundScheduleProvider);
    final notifier = ref.read(backgroundScheduleProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppSwitchListTile(
          value: schedule.enabled,
          title: Text(s.title),
          subtitle: Text(s.subtitle),
          onChanged: notifier.setEnabled,
        ),
        if (schedule.enabled) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Text(
              s.hint,
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).hintColor,
              ),
            ),
          ),
          for (final e in schedule.entries)
            _EntryRow(key: ValueKey(e.minutes), entry: e),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () => _add(context, ref),
                icon: const Icon(Icons.add),
                label: Text(s.addEntry),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _EntryRow extends ConsumerStatefulWidget {
  const _EntryRow({required this.entry, super.key});

  final BackgroundScheduleEntry entry;

  @override
  ConsumerState<_EntryRow> createState() => _EntryRowState();
}

class _EntryRowState extends ConsumerState<_EntryRow> {
  late final TextEditingController _controller = TextEditingController(
    text: _hex(widget.entry.color),
  );
  bool _invalid = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _changeTime() async {
    final e = widget.entry;
    final picked = await pickTimeOfDay(
      context,
      initialTime: TimeOfDay(hour: e.minutes ~/ 60, minute: e.minutes % 60),
    );
    if (picked == null) return;
    final n = ref.read(backgroundScheduleProvider.notifier);
    await n.removeEntry(e);
    await n.addEntry(
      BackgroundScheduleEntry(picked.hour * 60 + picked.minute, e.color),
    );
  }

  Future<void> _apply(String text) async {
    final color = tryParseHexColor(text);
    setState(() => _invalid = color == null);
    if (color == null) return;
    final n = ref.read(backgroundScheduleProvider.notifier);
    await n.addEntry(
      BackgroundScheduleEntry(widget.entry.minutes, color.withAlpha(0xFF)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(backgroundScheduleStringsProvider);
    final uid = ref.watch(authStateProvider).value?.uid;
    final kiwami = uid != null && ref.watch(isKiwamiProvider(uid));
    final e = widget.entry;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: kColorCodeFieldWidth,
            child: Row(
              children: [
                TextButton(
                  onPressed: _changeTime,
                  child: Text(
                    _time(e.minutes),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 22,
                  height: 22,
                  decoration: appBoxDecoration(
                    context,
                    color: e.color,
                    shape: BoxShape.circle,
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          if (!kiwami)
            // 極みでない間は、カラーコードを入力させず、プリセットから選び直す（2026-12-05）。
            SizedBox(
              width: kColorCodeFieldWidth,
              child: Row(
                children: [
                  TextButton.icon(
                    onPressed: () async {
                      final c = await showBackgroundPresetDialog(
                        context,
                        current: e.color,
                        allowCustom: false,
                      );
                      if (c == null) return;
                      await ref
                          .read(backgroundScheduleProvider.notifier)
                          .addEntry(
                            BackgroundScheduleEntry(
                              e.minutes,
                              c.withAlpha(0xFF),
                            ),
                          );
                    },
                    icon: const Icon(Icons.palette_outlined),
                    label: Text(s.pickColor),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: s.delete,
                    onPressed: () => ref
                        .read(backgroundScheduleProvider.notifier)
                        .removeEntry(widget.entry),
                  ),
                ],
              ),
            )
          else
            ColorCodeField(
              controller: _controller,
              currentColor: e.color,
              errorText: _invalid ? s.invalidColor : null,
              onApply: _apply,
              extraActions: [
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: s.delete,
                  onPressed: () => ref
                      .read(backgroundScheduleProvider.notifier)
                      .removeEntry(widget.entry),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
