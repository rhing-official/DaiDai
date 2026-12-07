import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// iPhone・iPadで、下の操作バーの分に空く余白を詰める（2026-12-07）。
///
/// iOSの下の安全な領域（iPhoneは約34pt、iPadは約20pt）をそのまま空けると、メニューチップの下や
/// 一覧の下に大きな余白が出る。操作バーに重ならない最小限の[kIosBottomInset]まで減らす。
/// 中の`SafeArea`は、この値を使う。iOSのアプリ以外では何も変えない。
const kIosBottomInset = 6.0;

class IosHomeIndicatorInset extends StatelessWidget {
  const IosHomeIndicatorInset({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final ios = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    double trim(double value) => ios ? math.min(value, kIosBottomInset) : value;
    return MediaQuery(
      data: media.copyWith(
        padding: media.padding.copyWith(bottom: trim(media.padding.bottom)),
        viewPadding: media.viewPadding.copyWith(
          bottom: trim(media.viewPadding.bottom),
        ),
      ),
      child: child,
    );
  }
}
