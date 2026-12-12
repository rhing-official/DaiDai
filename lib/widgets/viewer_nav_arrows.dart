import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import '../theme/slant/slant_theme.dart';

/// モバイルの拡大表示か。表示物を1回タップすると操作部品（矢印・右上のメニュー・映像の
/// 中央ボタン）を隠す動きの対象（2026-11-06）。Android/iOS、又はPCでも幅が狭い
/// （短辺600dp未満＝アプリの「モバイル幅」）時に対象にする。
bool isMobileViewer(BuildContext context) =>
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS ||
    MediaQuery.sizeOf(context).shortestSide < 600;

/// 隠す時のフェードの長さ。
const kViewerChromeFade = Duration(milliseconds: 150);

/// 画像・映像・PDFの拡大表示の、縦の中央・左右の端の前後矢印（2026-10-30追加）。
/// 先頭（[index] == 0）では左を、末尾（[index] == [count] - 1）では右を出さない
/// （1件だけなら両方出さない）。左は前、右は次（スワイプと同じ向き）。
class ViewerNavArrows extends StatelessWidget {
  const ViewerNavArrows({
    required this.index,
    required this.count,
    required this.onPrevious,
    required this.onNext,
    this.visible = true,
    super.key,
  });

  final int index;
  final int count;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  /// falseの間は透明になり、押せない。
  final bool visible;

  /// 左の矢印（前へ）を出すか。
  static bool showsPrevious(int index, int count) => count > 1 && index > 0;

  /// 右の矢印（次へ）を出すか。
  static bool showsNext(int index, int count) => count > 1 && index < count - 1;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: kViewerChromeFade,
        child: _buildArrows(),
      ),
    );
  }

  Widget _buildArrows() {
    return Stack(
      children: [
        if (showsPrevious(index, count))
          Positioned(
            left: 8,
            top: 0,
            bottom: 0,
            child: Center(
              child: _ArrowButton(
                icon: Icons.chevron_left,
                onPressed: onPrevious,
              ),
            ),
          ),
        if (showsNext(index, count))
          Positioned(
            right: 8,
            top: 0,
            bottom: 0,
            child: Center(
              child: _ArrowButton(icon: Icons.chevron_right, onPressed: onNext),
            ),
          ),
      ],
    );
  }
}

class _ArrowButton extends StatelessWidget {
  const _ArrowButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    // Webでは映像（プラットフォームビュー）がクリックを奪うため、
    // `PointerInterceptor`で受ける。
    return PointerInterceptor(
      child: Material(
        color: Colors.black.withValues(alpha: 0.55),
        shape: appCircle(context),
        child: InkWell(
          customBorder: appCircle(context),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, color: Colors.white, size: 28),
          ),
        ),
      ),
    );
  }
}
