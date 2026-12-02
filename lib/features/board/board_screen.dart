import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../models/app_user.dart';
import 'boards_popup.dart';

/// 狭い画面（スマホ）で、寄合一覧から談論を選んだ時に出す全画面（2026-12-02）。
/// 寄合の全画面（`/chat/group`・`/chat/dm`）と同じく、右からスライドして入る。
/// 広い画面は、寄合一覧の右隣のペインに[BoardPaneHost]をそのまま出す。
class BoardScreen extends StatelessWidget {
  const BoardScreen({
    required this.boardId,
    required this.isDm,
    required this.parentId,
    required this.currentUser,
    required this.canManage,
    required this.allMemberIds,
    super.key,
  });

  final String boardId;
  final bool isDm;
  final String parentId;
  final AppUser currentUser;
  final bool canManage;
  final List<String> allMemberIds;

  @override
  Widget build(BuildContext context) {
    void leave() {
      if (context.canPop()) context.pop();
    }

    return Scaffold(
      body: SafeArea(
        child: BoardPaneHost(
          boardId: boardId,
          isDm: isDm,
          parentId: parentId,
          currentUser: currentUser,
          canManage: canManage,
          allMemberIds: allMemberIds,
          onBack: leave,
          onGone: leave,
        ),
      ),
    );
  }
}
