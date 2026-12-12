/// 端末をまたいで同期する表示設定（設定タブのうち、SharedPreferencesだけで
/// 完結していた項目をFirestoreにも保存したもの）。
///
/// 各フィールドがnullなのは「まだどの端末でもこの設定を変更したことが無い」
/// ことを表す。ログイン時、nullのフィールドは同期対象から外れ、端末側の
/// 現在値（SharedPreferences由来）がそのまま使われる（[UserRepository]の
/// 利用側・`applyRemoteUserPreferences`参照）。値はSharedPreferencesに
/// 保存している文字列/int表現とそのまま同じものを使う。
class AppUserPreferences {
  const AppUserPreferences({
    this.accentColorArgb,
    this.accentColorsArgb,
    this.gekigaBackgroundColorArgb,
    this.themeMode,
    this.darkVariant,
    this.appearanceColors,
    this.localeCode,
    this.sendKeyMode,
    this.stickerSendMode,
    this.draftSyncEnabled,
    this.joinVideoCameraOn,
    this.backgroundParticlesEnabled,
    this.bgmVolume,
    this.bgmPlayOrder,
    this.bgmTab,
    this.iconSplitMirrored,
    this.slidePickEnabled,
    this.tabSwitchUsesTransition,
    this.selectionWaterMotion,
    this.selectionMotion,
    this.animationPreference,
    this.customAppearanceEnabled,
    this.customAppearanceColor,
    this.chatLayoutStyle,
    this.slideTransitionStyle,
    this.messageTimeFormat,
    this.appUiStyle,
    this.designPins,
    this.fontPins,
    this.customAccentColorsArgb,
    this.customBackgroundColorsArgb,
    this.customFontColorsArgb,
    this.removedDefaultColorPresetsHex,
    this.uiPacks,
    this.conversationSortOrder,
    this.fontDesign,
    this.ringtoneSound,
    this.notificationSound,
    this.textColorLightArgb,
    this.textColorDarkArgb,
    this.onAccentColorArgb,
    this.onAccentColorLightArgb,
    this.onAccentColorDarkArgb,
    this.calendarWeekStart,
    this.calendarSystem,
    this.holidayRegions,
    this.holidayObservances,
    this.holidayReligions,
    this.guideSeen,
    this.communityPromptSeen,
  });

  static const empty = AppUserPreferences();

  final int? accentColorArgb;

  /// UIスタイル別のアクセントカラー（2026-11-08追加、キーは`AppUiStyle.name`）。
  /// 無いスタイルは旧来の共通の[accentColorArgb]に従う。
  final Map<String, int>? accentColorsArgb;
  final int? gekigaBackgroundColorArgb;
  final String? themeMode;

  /// ダークの種類（standard/soft/black、2026-11-17追加、null=標準）。
  final String? darkVariant;

  /// 外観ごとのフォントカラー・アクセント上の色とプリセット（2026-11-18、構造は`appearance_colors_provider.dart`）。
  final Map<String, dynamic>? appearanceColors;
  final String? localeCode;
  final String? sendKeyMode;
  final String? stickerSendMode;
  final bool? draftSyncEnabled;

  /// ビデオ通話に応答・参加した時にカメラをオンで入るか（2026-11-01追加、null=標準のオン）。
  final bool? joinVideoCameraOn;

  /// 背景の粒子と線を敷くか（2026-12-10追加、null=標準のオン）。以前は端末ごとの保存だった。
  final bool? backgroundParticlesEnabled;

  /// 通話のBGMの音量（スライダーの位置0〜1）と再生順（`BgmPlayOrder.name`）。前回の状態を
  /// 引き継ぐ（2026-11-16追加、null=標準の50%・順番）。
  final double? bgmVolume;
  final String? bgmPlayOrder;

  /// BGMのシートで最後に開いていたタブ（0: アーティスト別、1: アルバム、2: お気に入り、2026-11-16）。
  /// 曲・アルバムのidは端末固有の為、選んでいた曲・アルバムはアカウントに保存しない。
  final int? bgmTab;

  /// 「アイコン＋寄合一覧」を左右反転するか（2026-11-01、nullは標準のオフ）。
  final bool? iconSplitMirrored;

  /// 押したまま指を滑らせて選ぶ操作を使うか（2026-11-05追加、null=標準のオン）。
  final bool? slidePickEnabled;

  /// メニューチップの切り替えにも画面遷移の動きを使うか（2026-12-12）。
  final bool? tabSwitchUsesTransition;

  /// 選択色を水で移すか（2026-11-26追加、null=端末の既定）。
  final bool? selectionWaterMotion;

  /// 選択の動き（liquid／ring／none、2026-11-26追加）。旧[selectionWaterMotion]より優先する。
  final String? selectionMotion;

  /// アニメーションを動かすか（system／on／off、2026-12-08追加）。
  final String? animationPreference;

  /// カスタムの外観（背景色のカラーコード）を使うか、その色（ARGB、2026-11-26追加）。
  final bool? customAppearanceEnabled;
  final int? customAppearanceColor;

  final String? chatLayoutStyle;

  /// 画面遷移の動きの種類（2026-11-04追加、null=標準の「スライド＋滲み」）。
  final String? slideTransitionStyle;

  final String? messageTimeFormat;
  final String? appUiStyle;

  /// 設定>UIでピン留めしたデザインのid（2026-11-26、`style:<名>`・`pack:<id>`、留めた順）。
  final List<String>? designPins;

  /// 設定>フォントデザインで、ピン留めしたフォント（`FontDesign.name`、留めた順、2026-11-26追加）。
  final List<String>? fontPins;

  /// ユーザーが自分で登録したアクセントカラーの一覧（`accentColorArgb`
  /// とは別に、繰り返し使うために保存した色。2026-08-29追加）。
  final List<int>? customAccentColorsArgb;

  /// 背景色の登録色（2026-11-26追加、[customAccentColorsArgb]と同じ形式）。
  final List<int>? customBackgroundColorsArgb;

  /// カードの文字色の登録色（2026-10-31追加、[customAccentColorsArgb]と同じ形式）。
  final List<int>? customFontColorsArgb;

  /// ユーザーが長押しで削除した固定プリセットのhex文字列一覧
  /// （設定タブ`_kDefaultColorPresets`の要素のうち非表示化されたもの。
  /// 復活させる手段は無い、2026-09-15追加）。
  final List<String>? removedDefaultColorPresetsHex;

  /// UIパック3枠（2026-12-10）。空の枠は`null`。中身は`UiPack.toJson`の形。
  final List<dynamic>? uiPacks;

  /// 語らい一覧の並べ替え順（`ConversationSortOrder`のname、2026-09-02追加）。
  final String? conversationSortOrder;

  /// フォントデザイン（`FontDesign`のname、2026-09-06追加）。
  final String? fontDesign;

  /// 着信音（`SoundPreset.id`、又は`http`で始まるカスタムアップロード音源の
  /// ダウンロードURL、2026-09-06追加）。発信中に相手の応答を待つ間に聞く音も、
  /// 2026-12-10にこの設定へ統一した（旧: `callingSound`という別フィールド）。
  final String? ringtoneSound;

  /// 通知音（メッセージ受信音、Androidのみ対応。値の形式は[ringtoneSound]と
  /// 同じ、2026-09-06 Phase B追加）。
  final String? notificationSound;

  /// ユーザーが指定した文字色（フラット/ガラスの`colorScheme.onSurface`
  /// 相当、2026-09-14追加）。アクセントカラーと異なり背景とのコントラストが
  /// 直接可読性に関わる為、ライト/ダークで別々に保存する。
  final int? textColorLightArgb;
  final int? textColorDarkArgb;

  /// アクセント上の文字色。旧版は1色（0は自動）で、2026-11-14にライト用・ダーク用の2色に
  /// 分けた。旧フィールドは読み出しの移行にだけ使い、書き込まない。
  final int? onAccentColorArgb;
  final int? onAccentColorLightArgb;
  final int? onAccentColorDarkArgb;

  /// カレンダーの週の始まり（`CalendarWeekStart`のname、2026-10-04追加）。
  final String? calendarWeekStart;

  /// カレンダーの全体の暦（`CalendarSystem`のname、2026-11-05追加）。
  final String? calendarSystem;

  /// カレンダーに出す祝日・祭日・宗教上の祝日の選択（2026-11-05追加）。
  /// regionsがnullなら居住国に従う。
  final List<String>? holidayRegions;
  final bool? holidayObservances;
  final List<String>? holidayReligions;

  /// 初回の使い方ガイドの視聴状況（2026-10-17追加）。表示設定ではなく通過儀礼の
  /// 記録で、アカウント毎に持つ（別の端末でも再表示しない）。**null＝既存住人
  /// （この機能の追加前に登録済みで、初回ガイドは出さない）／false＝新規登録で
  /// 未視聴／true＝視聴済みまたはスキップ済み**。新規作成時に`false`で保存する。
  final bool? guideSeen;

  /// 「Rhingコミュニティ」への参加のおすすめを出したか（2026-11-11追加）。**null＝既存住人
  /// （出さない）／false＝新規登録で未表示／true＝表示済み**。新規作成時に`false`で保存し、
  /// 使い方ガイドの後のホームで1度だけ出す。
  final bool? communityPromptSeen;

  factory AppUserPreferences.fromJson(Map<String, dynamic>? json) {
    if (json == null) return empty;
    return AppUserPreferences(
      accentColorArgb: json['accentColorArgb'] as int?,
      accentColorsArgb: (json['accentColorsArgb'] as Map<String, dynamic>?)
          ?.map((key, value) => MapEntry(key, (value as num).toInt())),
      gekigaBackgroundColorArgb: json['gekigaBackgroundColorArgb'] as int?,
      themeMode: json['themeMode'] as String?,
      darkVariant: json['darkVariant'] as String?,
      appearanceColors: json['appearanceColors'] as Map<String, dynamic>?,
      localeCode: json['localeCode'] as String?,
      sendKeyMode: json['sendKeyMode'] as String?,
      stickerSendMode: json['stickerSendMode'] as String?,
      draftSyncEnabled: json['draftSyncEnabled'] as bool?,
      joinVideoCameraOn: json['joinVideoCameraOn'] as bool?,
      backgroundParticlesEnabled: json['backgroundParticlesEnabled'] as bool?,
      bgmVolume: (json['bgmVolume'] as num?)?.toDouble(),
      bgmPlayOrder: json['bgmPlayOrder'] as String?,
      bgmTab: (json['bgmTab'] as num?)?.toInt(),
      iconSplitMirrored: json['iconSplitMirrored'] as bool?,
      slidePickEnabled: json['slidePickEnabled'] as bool?,
      tabSwitchUsesTransition: json['tabSwitchUsesTransition'] as bool?,
      selectionWaterMotion: json['selectionWaterMotion'] as bool?,
      selectionMotion: json['selectionMotion'] as String?,
      animationPreference: json['animationPreference'] as String?,
      customAppearanceEnabled: json['customAppearanceEnabled'] as bool?,
      customAppearanceColor: (json['customAppearanceColor'] as num?)?.toInt(),
      chatLayoutStyle: json['chatLayoutStyle'] as String?,
      slideTransitionStyle: json['slideTransitionStyle'] as String?,
      messageTimeFormat: json['messageTimeFormat'] as String?,
      appUiStyle: json['appUiStyle'] as String?,
      designPins: (json['designPins'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      fontPins: (json['fontPins'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      customAccentColorsArgb: (json['customAccentColorsArgb'] as List<dynamic>?)
          ?.map((e) => e as int)
          .toList(),
      customBackgroundColorsArgb:
          (json['customBackgroundColorsArgb'] as List<dynamic>?)
              ?.map((e) => e as int)
              .toList(),
      customFontColorsArgb: (json['customFontColorsArgb'] as List<dynamic>?)
          ?.map((e) => e as int)
          .toList(),
      removedDefaultColorPresetsHex:
          (json['removedDefaultColorPresetsHex'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList(),
      uiPacks: json['uiPacks'] as List<dynamic>?,
      conversationSortOrder: json['conversationSortOrder'] as String?,
      fontDesign: json['fontDesign'] as String?,
      ringtoneSound: json['ringtoneSound'] as String?,
      notificationSound: json['notificationSound'] as String?,
      textColorLightArgb: json['textColorLightArgb'] as int?,
      textColorDarkArgb: json['textColorDarkArgb'] as int?,
      onAccentColorArgb: json['onAccentColorArgb'] as int?,
      onAccentColorLightArgb: json['onAccentColorLightArgb'] as int?,
      onAccentColorDarkArgb: json['onAccentColorDarkArgb'] as int?,
      calendarWeekStart: json['calendarWeekStart'] as String?,
      calendarSystem: json['calendarSystem'] as String?,
      holidayRegions: (json['holidayRegions'] as List?)?.cast<String>(),
      holidayObservances: json['holidayObservances'] as bool?,
      holidayReligions: (json['holidayReligions'] as List?)?.cast<String>(),
      guideSeen: json['guideSeen'] as bool?,
      communityPromptSeen: json['communityPromptSeen'] as bool?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (accentColorArgb != null) 'accentColorArgb': accentColorArgb,
      if (accentColorsArgb != null) 'accentColorsArgb': accentColorsArgb,
      if (gekigaBackgroundColorArgb != null)
        'gekigaBackgroundColorArgb': gekigaBackgroundColorArgb,
      if (themeMode != null) 'themeMode': themeMode,
      if (darkVariant != null) 'darkVariant': darkVariant,
      if (appearanceColors != null) 'appearanceColors': appearanceColors,
      if (localeCode != null) 'localeCode': localeCode,
      if (sendKeyMode != null) 'sendKeyMode': sendKeyMode,
      if (stickerSendMode != null) 'stickerSendMode': stickerSendMode,
      if (draftSyncEnabled != null) 'draftSyncEnabled': draftSyncEnabled,
      if (joinVideoCameraOn != null) 'joinVideoCameraOn': joinVideoCameraOn,
      if (backgroundParticlesEnabled != null)
        'backgroundParticlesEnabled': backgroundParticlesEnabled,
      if (bgmVolume != null) 'bgmVolume': bgmVolume,
      if (bgmPlayOrder != null) 'bgmPlayOrder': bgmPlayOrder,
      if (bgmTab != null) 'bgmTab': bgmTab,
      if (iconSplitMirrored != null) 'iconSplitMirrored': iconSplitMirrored,
      if (slidePickEnabled != null) 'slidePickEnabled': slidePickEnabled,
      if (tabSwitchUsesTransition != null)
        'tabSwitchUsesTransition': tabSwitchUsesTransition,
      if (selectionWaterMotion != null)
        'selectionWaterMotion': selectionWaterMotion,
      if (selectionMotion != null) 'selectionMotion': selectionMotion,
      if (animationPreference != null)
        'animationPreference': animationPreference,
      if (customAppearanceEnabled != null)
        'customAppearanceEnabled': customAppearanceEnabled,
      if (customAppearanceColor != null)
        'customAppearanceColor': customAppearanceColor,
      if (chatLayoutStyle != null) 'chatLayoutStyle': chatLayoutStyle,
      if (slideTransitionStyle != null)
        'slideTransitionStyle': slideTransitionStyle,
      if (messageTimeFormat != null) 'messageTimeFormat': messageTimeFormat,
      if (appUiStyle != null) 'appUiStyle': appUiStyle,
      if (designPins != null) 'designPins': designPins,
      if (fontPins != null) 'fontPins': fontPins,
      if (customAccentColorsArgb != null)
        'customAccentColorsArgb': customAccentColorsArgb,
      if (customBackgroundColorsArgb != null)
        'customBackgroundColorsArgb': customBackgroundColorsArgb,
      if (customFontColorsArgb != null)
        'customFontColorsArgb': customFontColorsArgb,
      if (removedDefaultColorPresetsHex != null)
        'removedDefaultColorPresetsHex': removedDefaultColorPresetsHex,
      if (uiPacks != null) 'uiPacks': uiPacks,
      if (conversationSortOrder != null)
        'conversationSortOrder': conversationSortOrder,
      if (fontDesign != null) 'fontDesign': fontDesign,
      if (ringtoneSound != null) 'ringtoneSound': ringtoneSound,
      if (notificationSound != null) 'notificationSound': notificationSound,
      if (textColorLightArgb != null) 'textColorLightArgb': textColorLightArgb,
      if (textColorDarkArgb != null) 'textColorDarkArgb': textColorDarkArgb,
      if (onAccentColorArgb != null) 'onAccentColorArgb': onAccentColorArgb,
      if (onAccentColorLightArgb != null)
        'onAccentColorLightArgb': onAccentColorLightArgb,
      if (onAccentColorDarkArgb != null)
        'onAccentColorDarkArgb': onAccentColorDarkArgb,
      if (calendarWeekStart != null) 'calendarWeekStart': calendarWeekStart,
      if (calendarSystem != null) 'calendarSystem': calendarSystem,
      if (holidayRegions != null) 'holidayRegions': holidayRegions,
      if (holidayObservances != null) 'holidayObservances': holidayObservances,
      if (holidayReligions != null) 'holidayReligions': holidayReligions,
      if (guideSeen != null) 'guideSeen': guideSeen,
      if (communityPromptSeen != null)
        'communityPromptSeen': communityPromptSeen,
    };
  }
}
