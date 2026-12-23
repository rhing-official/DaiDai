import 'package:flutter/material.dart';

import '../../theme/gekiga/gekiga_colors.dart';
import '../../widgets/accent_banner.dart';
import '../../theme/gekiga/gekiga_theme.dart';

/// 絶縁・既読オン/オフの提案バナー（`chat_panes.dart`）の共通レイアウト
/// （2026-10-11追加）。幅が[narrowBreakpoint]未満（モバイル等）ならメッセージ文と
/// ボタン群を2段（文の下に右寄せのボタン）に分け、それ以上なら1行に並べる。
///
/// 外枠は[AccentBannerSurface]で、アクセントカラーを付ける（2026-12-07、以前は中立色の面）。
/// 文字色は外枠が与えるので、[message]の`Text`は色を指定しない。
class ProposalBannerLayout extends StatelessWidget {
  const ProposalBannerLayout({
    required this.message,
    required this.actions,
    super.key,
  });

  final Widget message;
  final List<Widget> actions;

  /// ホーム・管理画面のナビチップと同じ、狭い/広いの境目。
  static const narrowBreakpoint = 600.0;

  @override
  Widget build(BuildContext context) {
    return AccentBannerSurface(
      gekiga: (child) => Container(
        decoration: BoxDecoration(
          color: GekigaColors.panel,
          border: Border.all(color: GekigaColors.onPanel, width: 3),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: DefaultTextStyle.merge(
            style: TextStyle(color: gekigaTextColor(context)),
            child: child,
          ),
        ),
      ),
      // チョークは線の枠の中なので、そのままの文字色で描く。
      child: _content(),
    );
  }

  Widget _content() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < narrowBreakpoint;
        final buttons = Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.end,
          children: actions,
        );
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: narrow
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    message,
                    const SizedBox(height: 4),
                    Align(alignment: Alignment.centerRight, child: buttons),
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: message),
                    buttons,
                  ],
                ),
        );
      },
    );
  }
}

/// 提案バナーの「同意する」ボタン用スタイル。他の「大事な選択を確定させる
/// ボタン」と同じ固定の濃い赤＋白文字（外観・ライト/ダークに関わらず同じ。
/// `colorScheme.error`はダークで薄く、ライトで濃すぎるため使わない）。
ButtonStyle proposalAcceptButtonStyle() => FilledButton.styleFrom(
  backgroundColor: Colors.red.shade700,
  foregroundColor: Colors.white,
  // 赤系のアクセントカラーの面の上でも見分けられるよう、白い縁を付ける。
  side: const BorderSide(color: Colors.white, width: 1.5),
);
