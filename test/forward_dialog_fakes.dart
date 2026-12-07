import 'package:daidai/models/board.dart';
import 'package:daidai/models/conversation_sort_order.dart';
import 'package:daidai/models/notice.dart';
import 'package:daidai/providers/conversation_prefs_providers.dart';
import 'package:daidai/providers/conversation_sort_order_provider.dart';
import 'package:daidai/providers/repository_providers.dart';
import 'package:daidai/repositories/board_repository.dart';
import 'package:daidai/repositories/notice_repository.dart';

class FakeBoards implements BoardRepository {
  FakeBoards({this.boards = const [], this.cards = const []});

  final List<Board> boards;
  final List<BoardCard> cards;

  @override
  Stream<List<Board>> watchBoards({
    required bool isDm,
    required String parentId,
    required String userId,
  }) => Stream.value([
    for (final b in boards)
      if (b.parentId == parentId) b,
  ]);

  @override
  Stream<List<BoardCard>> watchCards({
    required bool isDm,
    required String parentId,
    required String boardId,
  }) => Stream.value(cards);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class FakeNotices implements NoticeRepository {
  FakeNotices([this.notices = const []]);

  final List<Notice> notices;

  @override
  Stream<List<Notice>> watchNotices({
    required bool isDm,
    required String parentId,
    required String userId,
  }) => Stream.value([
    for (final n in notices)
      if (n.parentId == parentId) n,
  ]);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// 転送先ポップアップが使う、談論・お触れ・並び順の差し替え。
forwardOverrides({BoardRepository? boards, NoticeRepository? notices}) => [
  initialConversationSortOrderProvider.overrideWithValue(
    ConversationSortOrder.recent,
  ),
  conversationPrefsProvider.overrideWith((ref, id) => Stream.value(const {})),
  boardRepositoryProvider.overrideWithValue(boards ?? FakeBoards()),
  noticeRepositoryProvider.overrideWithValue(notices ?? FakeNotices()),
];
