/// 未読の再通知の設定（2026-12-22）。`unreadReminderSettings/{uid}`に、本人だけが読み書きできる形で
/// 保存する。受け取った側が、読まないまま[hours]時間が過ぎたら、1回だけ、もう一度プッシュ通知する。
/// 通知を拒む時間帯は、この再通知にだけ効く（通常のメッセージの通知は、いつでも届く）。
class UnreadReminderSettings {
  const UnreadReminderSettings({
    this.hours = 0,
    this.quietStartMin,
    this.quietEndMin,
    this.utcOffsetMinutes = 0,
  });

  /// 再通知までの時間（1〜24）。0は、再通知しない。
  final int hours;

  /// 通知を拒む時間帯の、始まりと終わり（0〜1439、1日の中の分）。どちらかが無ければ、時間帯なし。
  /// 始まりが終わりより後なら、日付をまたぐ（例: 23:00から7:00）。
  final int? quietStartMin;
  final int? quietEndMin;

  /// 保存した端末の、UTCとの差（分）。サーバーが、時間帯を、この時差で見る。
  final int utcOffsetMinutes;

  static const maxHours = 24;
  static const off = UnreadReminderSettings();

  bool get enabled => hours > 0;

  /// 通知を拒む時間帯を使っているか。始まりと終わりが同じなら、時間帯なしと同じ。
  bool get hasQuietWindow =>
      quietStartMin != null &&
      quietEndMin != null &&
      quietStartMin != quietEndMin;

  UnreadReminderSettings copyWith({
    int? hours,
    int? quietStartMin,
    int? quietEndMin,
    bool clearQuietWindow = false,
    int? utcOffsetMinutes,
  }) {
    return UnreadReminderSettings(
      hours: hours ?? this.hours,
      quietStartMin: clearQuietWindow
          ? null
          : (quietStartMin ?? this.quietStartMin),
      quietEndMin: clearQuietWindow ? null : (quietEndMin ?? this.quietEndMin),
      utcOffsetMinutes: utcOffsetMinutes ?? this.utcOffsetMinutes,
    );
  }

  /// 欠けた値・範囲外の値は、安全な側（再通知しない・時間帯なし）に倒す。
  factory UnreadReminderSettings.fromJson(Map<String, dynamic>? json) {
    if (json == null) return off;
    int? minute(Object? v) => v is int && v >= 0 && v < 24 * 60 ? v : null;
    final h = json['hours'];
    final offset = json['utcOffsetMinutes'];
    return UnreadReminderSettings(
      hours: h is int && h >= 0 && h <= maxHours ? h : 0,
      quietStartMin: minute(json['quietStartMin']),
      quietEndMin: minute(json['quietEndMin']),
      utcOffsetMinutes: offset is int && offset >= -840 && offset <= 840
          ? offset
          : 0,
    );
  }

  /// 保存する値。時間帯が無い時は、項目ごと書かない（`firestore.rules`が型を検査する）。
  Map<String, dynamic> toJson() => {
    'hours': hours,
    if (hasQuietWindow) 'quietStartMin': quietStartMin,
    if (hasQuietWindow) 'quietEndMin': quietEndMin,
    'utcOffsetMinutes': utcOffsetMinutes,
  };

  @override
  bool operator ==(Object other) =>
      other is UnreadReminderSettings &&
      other.hours == hours &&
      other.quietStartMin == quietStartMin &&
      other.quietEndMin == quietEndMin &&
      other.utcOffsetMinutes == utcOffsetMinutes;

  @override
  int get hashCode =>
      Object.hash(hours, quietStartMin, quietEndMin, utcOffsetMinutes);
}
