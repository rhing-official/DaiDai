import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 寄合ごとのメンバーの覚え（端末のメモリだけ）。寄合を切り替えると画面が作り直され、寄合の
/// 一覧が届くまで、切り替え先のメンバーが分からない。その間の名前の行に使う（2026-12-07）。
/// 閲覧の範囲や権限の判定には使わない。
class RoomMemberMemory {
  final Map<String, List<String>> _members = {};

  void remember(String groupId, String roomId, List<String> memberIds) {
    _members['$groupId/$roomId'] = memberIds;
  }

  List<String>? recall(String groupId, String roomId) =>
      _members['$groupId/$roomId'];
}

final roomMemberMemoryProvider = Provider((ref) => RoomMemberMemory());

/// 名前の行に出すメンバー。届いた値、覚えた値の順に使う。どちらも無ければ`pending`で、
/// 人数とアイコンを確定させない。寄合がオフの広場は、広場の全員。
({List<String> memberIds, bool pending}) nameLineMembers({
  required bool roomsEnabled,
  required List<String> groupMemberIds,
  required List<String>? loaded,
  required List<String>? remembered,
}) {
  if (!roomsEnabled) return (memberIds: groupMemberIds, pending: false);
  final known = loaded ?? remembered;
  return (memberIds: known ?? groupMemberIds, pending: known == null);
}
