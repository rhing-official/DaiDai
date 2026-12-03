import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../models/app_user.dart';
import '../../models/group.dart';
import 'notice_pane.dart';

/// 狭い画面（スマホ）で、寄合一覧からお触れを選んだ時に出す全画面（2026-12-03）。
/// 談論の全画面（`BoardScreen`）・寄合の全画面と同じく、右からスライドして入り、右スワイプで
/// 一覧へ戻る。広い画面は、寄合一覧の右隣のペインに[NoticePaneHost]をそのまま出す。
class NoticeScreen extends StatelessWidget {
  const NoticeScreen({
    required this.noticeId,
    required this.group,
    required this.currentUser,
    super.key,
  });

  final String noticeId;
  final Group group;
  final AppUser currentUser;

  @override
  Widget build(BuildContext context) {
    void leave() {
      if (context.canPop()) context.pop();
    }

    return Scaffold(
      body: SafeArea(
        child: NoticePaneHost(
          noticeId: noticeId,
          group: group,
          currentUser: currentUser,
          onGone: leave,
        ),
      ),
    );
  }
}
