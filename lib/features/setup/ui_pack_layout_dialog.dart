import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/taste_quiz_strings.dart';
import '../../models/nav_chip_layout.dart';
import '../../models/talks_list_layout_style.dart';
import '../../providers/category_list_alignment_provider.dart';
import '../../widgets/toggles/app_radio.dart' show AppRadioMark;
import 'taste_snapshot.dart';
import 'ui_packs.dart';

/// UIパックの「配置を決める」（2026-12-10）。画面の種類ごとに、メニューチップの揃え・
/// 項目一覧の揃え・語らい一覧の形を、パックへ先に決める。選ぶと、その場でパックへ保存する。
/// 「変えない」は、パックを適用しても、その端末の値をそのままにする。
Future<void> showUiPackLayoutDialog(BuildContext context, int index) =>
    showDialog<void>(
      context: context,
      builder: (_) => _UiPackLayoutDialog(index: index),
    );

class _UiPackLayoutDialog extends ConsumerWidget {
  const _UiPackLayoutDialog({required this.index});

  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(tasteQuizStringsProvider);
    final l = strings.layout;
    final pack = ref.watch(uiPacksProvider)[index];
    if (pack == null) return const SizedBox.shrink();
    final snap = pack.snapshot;

    Future<void> update(TasteSnapshot next) => ref
        .read(uiPacksProvider.notifier)
        .setSlot(index, pack.copyWith(snapshot: next));

    // 左右・上下の名前。狭い画面のチップは左・中央・右、広い画面は上・中央・下。
    final horizontal = {
      NavChipAlignment.start: l['left']!,
      NavChipAlignment.center: l['center']!,
      NavChipAlignment.end: l['right']!,
    };
    final vertical = {
      NavChipAlignment.start: l['top']!,
      NavChipAlignment.center: l['center']!,
      NavChipAlignment.end: l['bottom']!,
    };
    final listVerticalNames = {
      CategoryListVertical.top: l['top']!,
      CategoryListVertical.center: l['center']!,
      CategoryListVertical.bottom: l['bottom']!,
    };
    final talksNames = {
      TalksListLayoutStyle.iconSplit: l['split']!,
      TalksListLayoutStyle.standard: l['plain']!,
    };
    Map<ListAlign, String> listAlignNames(Map<NavChipAlignment, String> base) =>
        {
          ListAlign.follow: l['follow']!,
          ListAlign.start: base[NavChipAlignment.start]!,
          ListAlign.center: base[NavChipAlignment.center]!,
          ListAlign.end: base[NavChipAlignment.end]!,
        };

    return AlertDialog(
      title: Text(l['title']!),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l['hint']!),
              _Section(l['narrow']!),
              _Group<NavChipAlignment>(
                title: l['chip']!,
                names: horizontal,
                selected: snap.chipAlignment,
                onSelect: (v) => update(snap.copyWith(chipAlignment: v)),
              ),
              _Group<CategoryListVertical>(
                title: l['listVertical']!,
                names: listVerticalNames,
                selected: snap.listVertical,
                keepLabel: l['keep']!,
                onSelect: (v) => update(snap.copyWith(listVertical: () => v)),
              ),
              _Group<ListAlign>(
                title: l['listHorizontal']!,
                names: listAlignNames(horizontal),
                selected: snap.listHorizontal,
                keepLabel: l['keep']!,
                onSelect: (v) => update(snap.copyWith(listHorizontal: () => v)),
              ),
              _Group<TalksListLayoutStyle>(
                title: l['talks']!,
                names: talksNames,
                selected: snap.talksList,
                onSelect: (v) => update(snap.copyWith(talksList: v)),
              ),
              _Section(l['wide']!),
              _Group<NavChipAlignment>(
                title: l['chip']!,
                names: vertical,
                selected: snap.chipAlignmentWide,
                keepLabel: l['keep']!,
                onSelect: (v) =>
                    update(snap.copyWith(chipAlignmentWide: () => v)),
              ),
              _Group<ListAlign>(
                title: l['listVerticalWide']!,
                names: listAlignNames(vertical),
                selected: snap.listVerticalWide,
                keepLabel: l['keep']!,
                onSelect: (v) =>
                    update(snap.copyWith(listVerticalWide: () => v)),
              ),
              _Group<TalksListLayoutStyle>(
                title: l['talks']!,
                names: talksNames,
                selected: snap.talksListWide,
                onSelect: (v) => update(snap.copyWith(talksListWide: v)),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).closeButtonLabel),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 4),
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
    ),
  );
}

/// 1項目分のラジオの組。[keepLabel]を渡すと、末尾に「変えない」（値は`null`）を足す。
class _Group<T> extends StatelessWidget {
  const _Group({
    required this.title,
    required this.names,
    required this.selected,
    required this.onSelect,
    this.keepLabel,
  });

  final String title;
  final Map<T, String> names;
  final T? selected;
  final ValueChanged<T?> onSelect;
  final String? keepLabel;

  @override
  Widget build(BuildContext context) {
    Widget row(T? value, String label) => InkWell(
      onTap: () => onSelect(value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            AppRadioMark(selected: selected == value, group: this),
            const SizedBox(width: 12),
            Expanded(child: Text(label)),
          ],
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          for (final e in names.entries) row(e.key, e.value),
          if (keepLabel != null) row(null, keepLabel!),
        ],
      ),
    );
  }
}
