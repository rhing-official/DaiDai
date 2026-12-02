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

/// 看板の面の上の、箱の左上の位置（論理px）。
class BoardPoint {
  const BoardPoint(this.x, this.y);

  final double x;
  final double y;

  factory BoardPoint.fromJson(Map<String, dynamic> json) => BoardPoint(
    (json['x'] as num?)?.toDouble() ?? 0,
    (json['y'] as num?)?.toDouble() ?? 0,
  );

  Map<String, dynamic> toJson() => {'x': x, 'y': y};

  @override
  bool operator ==(Object other) =>
      other is BoardPoint && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);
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
    this.positions = const {},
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

  /// 看板の面での、箱（列）の位置。列のid→位置。無い列は、今までの横一列の並びに置く
  /// （`lib/utils/board_layout.dart`）。談論のメンバーなら誰でも動かせる（2026-12-02）。
  final Map<String, BoardPoint> positions;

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
      positions: _positionsFrom(json['positions']),
    );
  }

  static Map<String, BoardPoint> _positionsFrom(Object? raw) {
    if (raw is! Map) return const {};
    return {
      for (final e in raw.entries)
        if (e.value is Map)
          e.key as String: BoardPoint.fromJson(
            Map<String, dynamic>.from(e.value as Map),
          ),
    };
  }

  Map<String, dynamic> toJson() => {
    'parentId': parentId,
    'name': name,
    'isPrivate': isPrivate,
    'memberIds': memberIds,
    'columns': [for (final c in columns) c.toJson()],
    'createdBy': createdBy,
    'createdAt': createdAt ?? FieldValue.serverTimestamp(),
    if (positions.isNotEmpty)
      'positions': {for (final e in positions.entries) e.key: e.value.toJson()},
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
  };
}
