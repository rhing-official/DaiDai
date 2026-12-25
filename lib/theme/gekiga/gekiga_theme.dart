import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app_theme.dart';
import '../app_theme_extras.dart';
import 'gekiga_colors.dart';

/// 劇画スタイルのテーマである目印。`BuildContext`だけで見分ける部品が使う。
class GekigaThemeMarker extends ThemeExtension<GekigaThemeMarker> {
  const GekigaThemeMarker({this.backgroundInk = GekigaColors.onPanel});

  /// ブロックの外、背景の上に直接置く文字・アイコンの色（設定のフォントカラー、無ければ白）。
  final Color backgroundInk;

  @override
  GekigaThemeMarker copyWith({Color? backgroundInk}) =>
      GekigaThemeMarker(backgroundInk: backgroundInk ?? this.backgroundInk);

  @override
  GekigaThemeMarker lerp(ThemeExtension<GekigaThemeMarker>? other, double t) =>
      this;
}

bool isGekigaTheme(BuildContext context) =>
    Theme.of(context).extension<GekigaThemeMarker>() != null;

/// 劇画の、黒い面の上の文字・アイコンの色。白に固定する（2026-12-25、ユーザー指示）。
/// 背景の上の文字は[gekigaBackgroundInk]を使う。
Color gekigaTextColor(BuildContext context) => GekigaColors.onPanel;

/// 劇画の、背景の上に直接置く文字・アイコンの色。劇画でなければnullなので、
/// `copyWith(color: ...)`や`TextStyle(color: ...)`へそのまま渡せる。
Color? gekigaBackgroundInk(BuildContext context) =>
    Theme.of(context).extension<GekigaThemeMarker>()?.backgroundInk;

/// 劇画UIスタイル用のThemeData。flatスタイル（[AppTheme]）のように
/// アクセントカラーをColorScheme全体の種にはせず、背景色だけを
/// 呼び出し元から受け取る（それ以外＝黒・白のモノクロ部分は完全固定、
/// 2026-08-04変更。以前はFABなど一部にアクセントカラーを残す方針
/// だったが、ユーザー指摘により完全無効化した）。背景色は
/// 2026-08-05よりユーザーが設定タブから編集可能になり
/// （[gekigaBackgroundColorProvider]参照）、既定値は
/// [kDefaultGekigaBackgroundColor]（[GekigaColors.background]と同じ赤）。
/// themeMode（ライト/ダーク）に関わらず常に同じ見た目にする為、
/// light/darkの2関数を分けず単一のThemeDataを返す（2026-07-30新規）。
class GekigaTheme {
  GekigaTheme._();

  static ThemeData build(
    Color backgroundColor, {
    String? fontFamily,
    Color? textColor,
  }) {
    // 黒いブロックの上の文字・アイコンは白に固定する。設定のフォントカラーは、
    // 背景の上の文字だけに使う（[gekigaBackgroundInk]）。
    const ink = GekigaColors.onPanel;
    final backgroundInk = textColor ?? GekigaColors.onPanel;
    // `ColorScheme.dark()`をそのまま土台にすると、ここで明示的に
    // 上書きしていないトークン（primaryContainer・tertiary・
    // surfaceContainerHighest・outline等）にMaterial既定のダークテーマ色
    // （紫系）が残ってしまい、「背景以外は全てモノクロに」という要件を
    // 満たせない（リアクションチップの塗り色等で実際に漏れていた）。
    // 彩度ゼロのグレーをseedにした`ColorScheme.fromSeed`を土台にすることで、
    // 明示的に上書きしないトークンも含めて無彩色のグレー階調に揃える。
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: Colors.grey,
          brightness: Brightness.dark,
        ).copyWith(
          surface: backgroundColor,
          onSurface: ink,
          primary: GekigaColors.onPanel,
          onPrimary: GekigaColors.panel,
          secondary: GekigaColors.panel,
          onSecondary: GekigaColors.onPanel,
          // `onSurfaceVariant`/`outline`/`outlineVariant`はfromSeedの既定だと
          // 中間グレーになり、説明文・仕切り線が灰色に見えてしまっていた
          // （2026-08-04発覚・修正）。他の劇画UI要素と同じ白系に統一する。
          onSurfaceVariant: ink,
          outline: GekigaColors.onPanel,
          outlineVariant: GekigaColors.onPanel.withValues(alpha: 0.24),
          // surfaceContainer系ロール（PopupMenuButtonのメニュー背景は
          // surfaceContainer、Dialogの背景はsurfaceContainerHighを使う）
          // も同様にfromSeedの既定（seedがgreyのため中間グレー）のまま
          // 上書きし忘れていた（2026-08-30修正）。背景寄りのLowest/Lowは
          // 実際の背景色に、カード寄りのContainer/High/Highestは
          // cardThemeと同じGekigaColors.panel（黒）に揃える。
          surfaceContainerLowest: backgroundColor,
          surfaceContainerLow: backgroundColor,
          surfaceContainer: GekigaColors.panel,
          surfaceContainerHigh: GekigaColors.panel,
          surfaceContainerHighest: GekigaColors.panel,
        );

    // 本文はユーザーが選んだフォントデザイン（[fontFamily]、未選択時は
    // システム既定のまま）に従う（2026-09-07、劇画も対象化）。太字ラテン体
    // フォント（Anton、日本語グリフ非対応）はdisplayLarge/Medium/Smallと
    // いう、このアプリでは現状ほぼ使われていない「英数字主体の大きな
    // 見出し・ロゴ・カウンター表示」向けの置き場所だけに、ユーザーの
    // フォント選択とは独立した劇画の固定アイデンティティ要素として
    // 常に上書きする（`.merge`が`.apply`の後に効くため、下の
    // `fontFamily: fontFamily`の指定を上書きする形になる）。
    final baseText = ThemeData.dark().textTheme.apply(
      bodyColor: ink,
      displayColor: ink,
      fontFamily: fontFamily,
    );
    final displayStyle = GoogleFonts.anton();
    final textTheme = baseText.copyWith(
      displayLarge: baseText.displayLarge?.merge(displayStyle),
      displayMedium: baseText.displayMedium?.merge(displayStyle),
      displaySmall: baseText.displaySmall?.merge(displayStyle),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: backgroundColor,
      colorScheme: colorScheme,
      textTheme: textTheme,
      // 色を指定しないアイコン（既定は白）も、文字と同じ色にする。
      iconTheme: IconThemeData(color: ink),
      // ボタン押下時の半透明円形の波紋（Material標準リップル）を廃止する
      // （2026-08-12、ミニマルな見た目を目指す方針）。
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PopSlidePageTransitionsBuilder(),
          TargetPlatform.iOS: PopSlidePageTransitionsBuilder(),
          TargetPlatform.macOS: PopSlidePageTransitionsBuilder(),
          TargetPlatform.windows: PopSlidePageTransitionsBuilder(),
          TargetPlatform.linux: PopSlidePageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: backgroundColor,
        foregroundColor: backgroundInk,
        elevation: 0,
        // ColorScheme.fromSeedが生成するsurfaceTintだけはcopyWithで
        // 上書きしていない為、Material3の既定挙動（スクロール時に
        // surfaceTintを背景に薄く重ねる）でメッセージ一覧をスクロール
        // すると上部バーだけ他の背景と違う色に見えていた
        // （2026-08-11修正）。
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: baseText.titleLarge?.copyWith(
          fontWeight: FontWeight.bold,
          color: backgroundInk,
        ),
      ),
      cardTheme: const CardThemeData(
        color: GekigaColors.panel,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: GekigaColors.panel,
          foregroundColor: ink,
          elevation: 0,
          minimumSize: const Size.fromHeight(52),
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
          textStyle: baseText.labelLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
      ),
      // Material3既定のFilledButton/OutlinedButtonは角丸＋ColorScheme由来の
      // 色が残る為、elevatedButtonThemeと同じ黒地白文字・角丸なしに揃える
      // （2026-08-04追加。ダイアログの保存/削除ボタン等がここに未対応だと
      // モノクロ化が徹底されない）。
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: GekigaColors.panel,
          foregroundColor: ink,
          elevation: 0,
          // outlinedButtonThemeと同じ白縁を付ける。ダイアログの背景も
          // GekigaColors.panel（黒）の為、縁が無いとボタンの境界が
          // 見えなくなる問題があった（2026-09-01発覚）。
          side: const BorderSide(color: GekigaColors.onPanel, width: 2),
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
          textStyle: baseText.labelLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          side: BorderSide(color: GekigaColors.onPanel),
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
          textStyle: baseText.labelLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: GekigaColors.panel,
        foregroundColor: ink,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      ),
      // TextButtonの文字色はMaterial3既定だとcolorScheme.primary（アクセント
      // 相当）になる。フラット・ガラスと同じ方針で中立色（onPanel＝白）に
      // 固定する（CLAUDE.md参照）。
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: colorScheme.onSurface),
      ),
      // 確認ダイアログのような短い文言のみのAlertDialogが、アクション行の
      // 幅に引っ張られて横長・縦潰れになる問題（2026-09-01発覚）を避ける為、
      // ダイアログ全体の最大幅を統一する（フラット・ガラスと同じ値）。
      dialogTheme: const DialogThemeData(
        constraints: BoxConstraints(maxWidth: 400),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: GekigaColors.panel,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide.none,
        ),
      ),
      // テキスト入力欄の選択ハイライト色。未指定だとMaterial既定の
      // colorScheme.primary（=GekigaColors.onPanel＝白）基準になるが、
      // それ自体が劇画の白黒方針に沿った値のため明示的に同じ色にする
      // （2026-09-14追加。黒背景に白文字の入力欄が大半のため白で問題ないが、
      // 白背景・黒文字固定のメッセージ入力欄だけはローカルに黒へ上書きする、
      // chat_screen.dart参照）。
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: GekigaColors.onPanel,
        selectionColor: GekigaColors.onPanel.withValues(alpha: 0.35),
        selectionHandleColor: GekigaColors.onPanel,
      ),
      dividerColor: GekigaColors.onPanel.withValues(alpha: 0.24),
      // ホバーで文言を出さない方針（CLAUDE.md）をFlutter標準ウィジェット
      // （DatePicker/TimePickerの入力方法切替ボタン等）にも適用する為の
      // 回避策。Tooltipを恒久的に無効化するAPIは無い為、実用上出現しない
      // 長さまでwaitDurationを伸ばす（2026-09-07追加）。
      tooltipTheme: const TooltipThemeData(waitDuration: Duration(days: 365)),
      // 劇画はテキスト・アイコンの重要度階調（`text_prominence_colors.dart`）
      // の対象外（背景色と衝突して視認性が落ちた過去の経緯がある為、
      // 白1色のまま）。`AppThemeExtras.textTertiary`は他スタイルと型を
      // 共有する為に必須だが、劇画の呼び出し元は自前のisGekiga分岐で
      // GekigaColors.onPanelを直接使うためこの値は実質参照されない。
      extensions: [
        GekigaThemeMarker(backgroundInk: backgroundInk),
        AppThemeExtras(floatingShadow: AppThemeExtras.none, textTertiary: ink),
      ],
    );
  }
}
