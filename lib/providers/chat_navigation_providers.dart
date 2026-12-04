import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/direct_message.dart';
import '../features/chat/talks_search.dart' show MessageSearchHit;
import '../models/group.dart';

/// プロフィールカードダイアログ等、`TalksTab`の外側（別のWidgetツリー）から
/// 「この一対を開いてほしい」と伝える為の一時的な橋渡し。`TalksTab`が
/// この値の変化を`ref.listen`で受け取り、自身の`_openDirectMessage`（一覧の
/// 一対をクリックした時と全く同じ処理）に渡してから、この値をnullに戻す。
///
/// 単純に`goRouterProvider`で`/chat/dm`にpushすると、左右分割表示
/// （`TalksTab`が自前のStateで一覧＋チャットを同時表示している構成）の時に
/// サイドバーごと覆う全画面ルートが積まれてしまい、一覧から開いた場合と
/// 見え方が変わってしまうバグがあった（2026-07-29修正）。
class PendingDmSelectionNotifier extends Notifier<DirectMessage?> {
  @override
  DirectMessage? build() => null;

  void set(DirectMessage dm) => state = dm;

  void clear() => state = null;
}

final pendingDmSelectionProvider =
    NotifierProvider<PendingDmSelectionNotifier, DirectMessage?>(
      PendingDmSelectionNotifier.new,
    );

/// [PendingDmSelectionNotifier]の広場版（2026-08-19追加、通話ミニ表示
/// タップでの復帰用）。`TalksTab`が同じ`ref.listen`パターンで受け取り、
/// `_openGroup`に渡す。
class PendingGroupSelectionNotifier extends Notifier<Group?> {
  @override
  Group? build() => null;

  void set(Group group) => state = group;

  void clear() => state = null;
}

final pendingGroupSelectionProvider =
    NotifierProvider<PendingGroupSelectionNotifier, Group?>(
      PendingGroupSelectionNotifier.new,
    );

/// 次に[pendingDmSelectionProvider]/[pendingGroupSelectionProvider]で開く会話を、
/// 一覧での「選択」ではなく、チャット画面そのものとして開く指定（2026-11-12）。
/// 通知のタップ用。アイコン＋寄合一覧のレイアウトでは、一覧で会話をタップしても
/// 1回目は選択（寄合一覧を出す）だけで、2回目でチャットが開く設計だが、通知は
/// 開きたい寄合が決まっているので、直接チャット画面を開く。`TalksTab`が読んで消す。
class PendingChatFullscreenNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

/// 通知のタップで開くお触れのid（2026-12-02）。広場を開いた後、広場の画面が、一覧にそのお触れが
/// あれば選択して、nullに戻す。
class PendingNoticeIdNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? value) => state = value;
}

final pendingNoticeIdProvider =
    NotifierProvider<PendingNoticeIdNotifier, String?>(
      PendingNoticeIdNotifier.new,
    );

/// 通知のタップで開く談論のid（2026-12-04）。[pendingNoticeIdProvider]と同じ仕組み。
class PendingBoardIdNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? value) => state = value;
}

final pendingBoardIdProvider =
    NotifierProvider<PendingBoardIdNotifier, String?>(
      PendingBoardIdNotifier.new,
    );

final pendingChatFullscreenProvider =
    NotifierProvider<PendingChatFullscreenNotifier, bool>(
      PendingChatFullscreenNotifier.new,
    );

/// 寄合一覧の左スワイプで開く、本物のメッセージ画面を、透明にして先に積んでおく間だけtrue
/// （2026-11-12）。スワイプの動きの最中に本物の画面を先に作って読み込ませ、開き切った
/// 瞬間に透明を解除してプレビューと入れ替える。入れ替えの瞬間に、本物の画面が空白の
/// まま見える（点滅する）のを防ぐ。画面の中身（木の形）は変えず、描かない・触れないだけ。
final ValueNotifier<bool> chatOpenHold = ValueNotifier<bool>(false);

/// 会話（一対/広場）の識別子。通話セッションがどの会話のものかを表す
/// （`ActiveCallSession.conversation`）。
sealed class ViewedConversation {
  const ViewedConversation();
}

class ViewedDm extends ViewedConversation {
  const ViewedDm(this.dmId);
  final String dmId;

  @override
  bool operator ==(Object other) => other is ViewedDm && other.dmId == dmId;

  @override
  int get hashCode => Object.hash(ViewedDm, dmId);
}

class ViewedGroup extends ViewedConversation {
  const ViewedGroup(this.groupId);
  final String groupId;

  @override
  bool operator ==(Object other) =>
      other is ViewedGroup && other.groupId == groupId;

  @override
  int get hashCode => Object.hash(ViewedGroup, groupId);
}

/// 語らい検索（`talks_search.dart`）のメッセージ内容検索結果をタップした時、
/// 該当メッセージまでジャンプ＆ハイライトするよう`ChatScreen`へ伝える一時的な
/// 橋渡し（2026-09-12追加、[pendingDmSelectionProvider]と同じ一度きり消費
/// パターン）。狭い画面のルートpushで新規に構築される`ChatScreen`・分割表示
/// （`TalksTab._isSplit`）で既に構築済みの`ChatScreen`のどちらも、初回build時に
/// [ChatScreen.conversationId]/`isDm`に加え`roomId`（2026-09-14追加、
/// メッセージ内容検索が会話の全寄合を対象にするようになった為）が
/// 一致するかを確認してから1回だけジャンプを実行し、この状態をクリアする。
/// 会話は一致するが`roomId`が一致しない場合（分割表示で別の寄合を表示中）は
/// 状態をクリアせず残す。`_DmDetailWithRoomsState`/`_GroupDetailWithRoomsState`
/// （`talks_tab.dart`）が別途この状態を監視して選択中の寄合を切り替え、
/// 寄合毎に再マウントされる新しい`ChatScreen`が改めてこの状態を拾う。
class PendingMessageJumpNotifier
    extends Notifier<(ViewedConversation, String, String)?> {
  @override
  (ViewedConversation, String, String)? build() => null;

  void set(ViewedConversation conversation, String messageId, String roomId) =>
      state = (conversation, messageId, roomId);

  void clear() => state = null;
}

final pendingMessageJumpProvider =
    NotifierProvider<
      PendingMessageJumpNotifier,
      (ViewedConversation, String, String)?
    >(PendingMessageJumpNotifier.new);

/// 戻る・進む（`BackStackController`）で履歴上の寄合へ戻る際に、その会話の
/// チャット本体（`TalksTab`の分割表示で寄合毎に保持している選択状態）へ
/// 「この寄合を表示して」と伝える橋渡し（2026-10-06追加）。`nonce`は同じ寄合を
/// 続けて要求しても変化として通知させる為の連番。
class RoomSelectionRequestNotifier
    extends Notifier<(ViewedConversation, String, int)?> {
  @override
  (ViewedConversation, String, int)? build() => null;

  void request(ViewedConversation conversation, String roomId) =>
      state = (conversation, roomId, (state?.$3 ?? 0) + 1);
}

final roomSelectionRequestProvider =
    NotifierProvider<
      RoomSelectionRequestNotifier,
      (ViewedConversation, String, int)?
    >(RoomSelectionRequestNotifier.new);

/// 語らい検索のメッセージ内容一致を「語らいタブで開いてほしい」と伝える
/// 橋渡し（2026-10-11追加、[pendingDmSelectionProvider]と同じ消費パターン）。
/// アイコン＋寄合一覧モード専用の検索フルページ（`TalksSearchScreen`）が、
/// `/chat/*`へ直接pushせず語らいタブへ戻って設定どおりの見え方で開くために使う。
class PendingMessageSearchHitNotifier extends Notifier<MessageSearchHit?> {
  @override
  MessageSearchHit? build() => null;

  void set(MessageSearchHit hit) => state = hit;

  void clear() => state = null;
}

final pendingMessageSearchHitProvider =
    NotifierProvider<PendingMessageSearchHitNotifier, MessageSearchHit?>(
      PendingMessageSearchHitNotifier.new,
    );
