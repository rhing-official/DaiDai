import '../l10n/country_data.dart';
import '../l10n/prefecture_data.dart';

/// 住人の居住地（自己申告、2026-10-16追加）。伝書鳩の距離計算・現地時間と、
/// 将来の安否確認に使う。利用状況の集計には使わない。GPSは使わない。2026-12-09から、聞くのは
/// 日本の都道府県だけ。それより前に保存した他の国とタイムゾーンは読めるように残す。
/// `users/{uid}/private/residence`に保存し、本人以外は読めない。
class Residence {
  const Residence({
    required this.countryCode,
    this.prefectureCode,
    this.timeZone,
  });

  /// 「日本以外」を選んだ人の[countryCode]。国は聞かないので、ISO 3166-1で
  /// 利用者が自由に使える`ZZ`を「不明な国」の印にする。
  static const outsideJapanCountryCode = 'ZZ';

  /// ISO 3166-1 alpha-2（必須）。日本なら`JP`、他は[outsideJapanCountryCode]。
  final String countryCode;

  /// 日本の場合のみ。`JP-13`形式（任意）。
  final String? prefectureCode;

  /// 以前の回答にだけ有る。IANA名。今の画面では保存しない。
  final String? timeZone;

  Country? get country => countryByCode(countryCode);

  /// 距離計算に使う代表座標。都道府県があれば県庁所在地、無ければ国の首都。
  ({double lat, double lng})? get coordinates {
    final prefecture = prefectureByCode(prefectureCode);
    if (prefecture != null) return (lat: prefecture.lat, lng: prefecture.lng);
    final c = country;
    if (c == null) return null;
    return (lat: c.lat, lng: c.lng);
  }

  /// 現地時間の計算に使うタイムゾーン（IANA名）。
  String? get effectiveTimeZone => timeZone ?? country?.timeZone;

  factory Residence.fromJson(Map<String, dynamic> json) {
    return Residence(
      countryCode: json['countryCode'] as String,
      prefectureCode: json['prefectureCode'] as String?,
      timeZone: json['timeZone'] as String?,
    );
  }

  /// `updatedAt`はリポジトリがサーバー時刻で付ける。
  Map<String, dynamic> toJson() => {
    'countryCode': countryCode,
    if (prefectureCode != null) 'prefectureCode': prefectureCode,
    if (timeZone != null) 'timeZone': timeZone,
  };

  @override
  bool operator ==(Object other) =>
      other is Residence &&
      other.countryCode == countryCode &&
      other.prefectureCode == prefectureCode &&
      other.timeZone == timeZone;

  @override
  int get hashCode => Object.hash(countryCode, prefectureCode, timeZone);
}
