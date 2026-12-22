import 'package:cloud_firestore/cloud_firestore.dart';

/// 談論の列（状態）。利用者が自分で作れる。並びは[Board.columns]の順。
class BoardColumn {
  const BoardColumn({required this.id, required this.name});

  final String id;
  final String name;

  factory BoardColumn.fromJson(Map<String, dynamic> json) =>
      BoardColumn(id: json['id'] as String, name: json['name'] as String);

  Map<String, dynamic> toJson() => {'id': id, 'name': name};

  BoardColumn copyWith({String? name}) =>
      BoardColumn(id: id, name: name ?? this.name);
}

/// 談論（プロジェクトボード）または内談論（鍵付き、2026-12-02追加）。
/// 広場は`groups/{id}/boards/{boardId}`、一対は`directMessages/{id}/boards/{boardId}`に置く。
class Board {
  const Board({
    required this.boardId,
    required this.parentId,
    required this.name,
    required this.isPrivate,
    required this.memberIds,
    required this.columns,
    required this.createdBy,
    this.createdAt,
  });

  final String boardId;

  /// 親の広場のid、または一対のid。
  final String parentId;
  final String name;

  /// 内談論か。
  final bool isPrivate;

  /// この談論を見られる人。寄合の`memberIds`と同じ非正規化で、`list`のルールがこの値で
  /// 判定する（クエリにも`arrayContains`が要る）。談論は広場の全員、内談論は個別に指定した人、
  /// 一対は2人。
  final List<String> memberIds;

  /// 列。並びがそのまま表示の並び。
  final List<BoardColumn> columns;
  final String createdBy;
  final Timestamp? createdAt;

  factory Board.fromJson(String boardId, Map<String, dynamic> json) {
    final columnsJson = json['columns'];
    return Board(
      boardId: boardId,
      parentId: json['parentId'] as String,
      name: json['name'] as String,
      isPrivate: json['isPrivate'] as bool? ?? false,
      memberIds: List<String>.from(json['memberIds'] as List? ?? const []),
      columns: columnsJson is List
          ? [
              for (final c in columnsJson)
                BoardColumn.fromJson(Map<String, dynamic>.from(c as Map)),
            ]
          : const [],
      createdBy: json['createdBy'] as String? ?? '',
      createdAt: json['createdAt'] as Timestamp?,
    );
  }

  Map<String, dynamic> toJson() => {
    'parentId': parentId,
    'name': name,
    'isPrivate': isPrivate,
    'memberIds': memberIds,
    'columns': [for (final c in columns) c.toJson()],
    'createdBy': createdBy,
    'createdAt': createdAt ?? FieldValue.serverTimestamp(),
  };
}

/// 談論のカード（話題）。返信は`cards/{cardId}/replies`に`Message`として入る。
class BoardCard {
  const BoardCard({
    required this.cardId,
    required this.boardId,
    required this.title,
    required this.columnId,
    required this.order,
    required this.createdBy,
    this.createdAt,
    this.lastReplyAt,
    this.replyCount = 0,
    this.dueAt,
    this.done = false,
    this.dueNotifiedFor,
    this.assigneeIds = const [],
  });

  final String cardId;
  final String boardId;
  final String title;

  /// 属する列の[BoardColumn.id]。列が消えた時は、表示側で先頭の列に寄せる。
  final String columnId;

  /// 列の中の並び（小さいほど上）。間に入れる時は前後の中間値にする。
  final double order;
  final String createdBy;
  final Timestamp? createdAt;
  final Timestamp? lastReplyAt;
  final int replyCount;

  /// 期限（日付と時刻、2026-12-22追加）。無ければnull。期限の日付の前日の朝9時（日本時間）に、
  /// 作成者と返信した人へ通知する（Cloud Functions `notifyBoardCardDue`）。
  final Timestamp? dueAt;

  /// 完了の印（2026-12-22追加）。付いたカードは通知しない。列の移動とは連動しない。
  final bool done;

  /// 通知済みの期限。サーバーだけが書く。`dueAt`と同じなら、もう通知した。
  final Timestamp? dueNotifiedFor;

  /// 担当者（2026-12-22追加）。談論のメンバーから選ぶ。担当者がいれば、期限の通知は担当者
  /// だけへ送る。いなければ、作成者と返信した人。選ばれた時にも通知する。`assignedBy`
  /// （最後に変えた人）は、書き込みの時だけ使うので、モデルには持たない。
  final List<String> assigneeIds;

  factory BoardCard.fromJson(
    String cardId,
    String boardId,
    Map<String, dynamic> json,
  ) {
    return BoardCard(
      cardId: cardId,
      boardId: boardId,
      title: json['title'] as String? ?? '',
      columnId: json['columnId'] as String? ?? '',
      order: (json['order'] as num? ?? 0).toDouble(),
      createdBy: json['createdBy'] as String? ?? '',
      createdAt: json['createdAt'] as Timestamp?,
      lastReplyAt: json['lastReplyAt'] as Timestamp?,
      replyCount: json['replyCount'] as int? ?? 0,
      dueAt: json['dueAt'] as Timestamp?,
      done: json['done'] as bool? ?? false,
      dueNotifiedFor: json['dueNotifiedFor'] as Timestamp?,
      assigneeIds: [
        for (final id in json['assigneeIds'] as List<dynamic>? ?? const [])
          if (id is String) id,
      ],
    );
  }

  Map<String, dynamic> toJson() => {
    'title': title,
    'columnId': columnId,
    'order': order,
    'createdBy': createdBy,
    'createdAt': createdAt ?? FieldValue.serverTimestamp(),
    'lastReplyAt': lastReplyAt,
    'replyCount': replyCount,
    'dueAt': dueAt,
    'done': done,
    'assigneeIds': assigneeIds,
  };
}
