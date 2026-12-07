import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/board_strings.dart';
import '../../l10n/vocabulary.dart';
import '../../models/app_ui_style.dart';
import '../../models/direct_message.dart';
import '../../models/group.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../providers/repository_providers.dart';
import '../../utils/auto_dismiss_banner.dart';
import '../board/boards_popup.dart';
import '../../widgets/app_text_context_menu.dart';

/// 広場の寄合を作るダイアログ（名前・内寄合にするか・見られる人）を出し、決まったら作る
/// （2026-12-02）。内寄合なら、選んだ人（ロールを選べばそのロールの人）と作成者だけが見られる。
/// 作らなかった・名前が空なら、何もしない。作った寄合のidを返す。
Future<String?> promptAndCreateGroupRoom(
  BuildContext context,
  WidgetRef ref, {
  required Group group,
  required String creatorId,
}) async {
  final s = ref.read(boardStringsProvider);
  final vocab = ref.read(vocabularyProvider);
  final isGlass = ref.read(appUiStyleProvider) == AppUiStyle.glass;
  final result = await showBoardDialog<_NewRoom>(
    context,
    isGlass: isGlass,
    title: Text(vocab.textChannel),
    content: _NewRoomForm(
      s: s,
      vocab: vocab,
      group: group,
      creatorId: creatorId,
    ),
    actions: const [],
  );
  if (result == null || result.name.isEmpty) return null;
  final room = await ref
      .read(groupRepositoryProvider)
      .createRoom(
        groupId: group.groupId,
        name: result.name,
        isPrivate: result.isPrivate,
        memberIds: result.isPrivate
            ? {...result.memberIds, creatorId}.toList()
            : null,
      );
  return room.roomId;
}

/// お触れを作るダイアログ（名前・内お触れにするか・見られる人）を出し、決まったら作る
/// （2026-12-02）。内お触れなら、選んだ人と作成者だけが見られる。作ったお触れのidを返す。
/// 広場は[group]、一対は[dm]を渡す。一対は名前だけで、内お触れは無い（2026-12-07）。
Future<String?> promptAndCreateNotice(
  BuildContext context,
  WidgetRef ref, {
  Group? group,
  DirectMessage? dm,
  required String creatorId,
}) async {
  assert((group == null) != (dm == null));
  final s = ref.read(boardStringsProvider);
  final vocab = ref.read(vocabularyProvider);
  final isGlass = ref.read(appUiStyleProvider) == AppUiStyle.glass;
  final result = await showBoardDialog<_NewRoom>(
    context,
    isGlass: isGlass,
    title: Text(s.noticeName),
    content: _NewRoomForm(
      s: s,
      vocab: vocab,
      group: group,
      creatorId: creatorId,
      forNotice: true,
    ),
    actions: const [],
  );
  if (result == null || result.name.isEmpty) return null;
  try {
    return await ref
        .read(noticeRepositoryProvider)
        .createNotice(
          isDm: dm != null,
          parentId: dm?.dmId ?? group!.groupId,
          name: result.name,
          isPrivate: result.isPrivate,
          memberIds: result.isPrivate
              ? {...result.memberIds, creatorId}.toList()
              : dm?.participants ?? group!.memberIds,
          createdBy: creatorId,
        );
  } catch (_) {
    // ルールで拒否された時など。握りつぶさず、バナーで知らせる。
    if (context.mounted) {
      showAutoDismissBanner(context, message: s.noticeFailed);
    }
    return null;
  }
}

/// 内寄合の、見られる人を変えるダイアログ（2026-12-02）。保存したらリポジトリへ書く。
Future<void> editPrivateRoomMembers(
  BuildContext context,
  WidgetRef ref, {
  required Group group,
  required Room room,
  required String currentUserId,
}) async {
  final s = ref.read(boardStringsProvider);
  final isGlass = ref.read(appUiStyleProvider) == AppUiStyle.glass;
  final selected = Set<String>.of(room.memberIds)..add(currentUserId);
  final ok = await showBoardDialog<bool>(
    context,
    isGlass: isGlass,
    title: Text(s.membersTitle),
    content: StatefulBuilder(
      builder: (context, setLocal) => SizedBox(
        width: 360,
        child: ViewerPicker(
          groupId: group.groupId,
          memberIds: group.memberIds,
          selected: selected,
          lockedId: currentUserId,
          onChanged: () => setLocal(() {}),
        ),
      ),
    ),
    actions: [
      Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(s.cancel),
        ),
      ),
      Builder(
        builder: (context) => FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(s.save),
        ),
      ),
    ],
  );
  if (ok != true) return;
  await ref
      .read(groupRepositoryProvider)
      .setRoomMembers(
        groupId: group.groupId,
        roomId: room.roomId,
        memberIds: {...selected, currentUserId}.toList(),
      );
}

class _NewRoom {
  const _NewRoom(this.name, this.isPrivate, this.memberIds);
  final String name;
  final bool isPrivate;
  final List<String> memberIds;
}

class _NewRoomForm extends StatefulWidget {
  const _NewRoomForm({
    required this.s,
    required this.vocab,
    this.group,
    required this.creatorId,
    this.forNotice = false,
  });

  /// trueなら、お触れを作るダイアログ（文言をお触れにする）。
  final bool forNotice;
  final BoardStrings s;
  final Vocabulary vocab;

  /// nullなら一対で、非公開の切り替えを出さない。
  final Group? group;
  final String creatorId;

  @override
  State<_NewRoomForm> createState() => _NewRoomFormState();
}

class _NewRoomFormState extends State<_NewRoomForm> {
  final _name = TextEditingController();
  bool _private = false;
  late final Set<String> _selected = {widget.creatorId};

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool _showNameError = false;

  void _submit() {
    final name = _name.text.trim();
    // 名前が空なら閉じず、入力欄の下に案内を出す。
    if (name.isEmpty) {
      setState(() => _showNameError = true);
      return;
    }
    Navigator.of(context).pop(_NewRoom(name, _private, _selected.toList()));
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    return SizedBox(
      width: 360,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              contextMenuBuilder: appTextContextMenu,
              controller: _name,
              autofocus: true,
              maxLength: 60,
              decoration: InputDecoration(
                hintText: widget.forNotice
                    ? s.noticeName
                    : widget.vocab.textChannel,
                errorText: _showNameError ? s.nameRequired : null,
              ),
              onChanged: (_) {
                if (_showNameError) setState(() => _showNameError = false);
              },
              onSubmitted: (_) => _submit(),
            ),
            if (widget.group != null)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.lock_outline),
                title: Text(
                  widget.forNotice
                      ? s.privateNoticeSwitch
                      : s.privateRoomSwitch,
                ),
                subtitle: Text(s.privateHint),
                value: _private,
                onChanged: (v) => setState(() => _private = v),
              ),
            if (_private)
              ViewerPicker(
                groupId: widget.group!.groupId,
                memberIds: widget.group!.memberIds,
                selected: _selected,
                lockedId: widget.creatorId,
                onChanged: () => setState(() {}),
              ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(s.cancel),
                ),
                const SizedBox(width: 8),
                FilledButton(onPressed: _submit, child: Text(s.createButton)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
