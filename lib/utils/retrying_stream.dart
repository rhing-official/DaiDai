import 'dart:async';

/// [source]が作るストリームが、エラーで終わった時に、少し待って作り直して購読し直す。
///
/// FirestoreのsnapshotsはエラーでストリームがErrorを流して終わると、その購読は戻らない。
/// `StreamProvider`はそのエラー状態のまま残り、アプリを再起動するまで直らない
/// （2026-12-13、Play版でメッセージ画面の名前がRhing Seedのまま戻らなかった件）。
/// エラーは呼び出し側へは流さず、成功するまで待ち時間を倍にして（[maxDelay]まで）繰り返す。
/// 値が1つでも流れたら、待ち時間は[initialDelay]へ戻す。
Stream<T> retryingStream<T>(
  Stream<T> Function() source, {
  Duration initialDelay = const Duration(seconds: 2),
  Duration maxDelay = const Duration(seconds: 30),
  void Function(Object error)? onError,
  Duration? stallAfter,
  void Function()? onStall,
}) {
  late final StreamController<T> controller;
  StreamSubscription<T>? sub;
  Timer? timer;
  Timer? stallTimer;
  var delay = initialDelay;

  void subscribe() {
    // 購読してから[stallAfter]の間、値もエラーも来なければ、止まっているとみなして知らせる。
    // エラーで終わらず、値も流れないまま止まる失敗（回線の切り替えなど）を、記録で見分ける為。
    stallTimer?.cancel();
    if (stallAfter != null && onStall != null) {
      stallTimer = Timer(stallAfter, onStall);
    }
    sub = source().listen(
      (value) {
        stallTimer?.cancel();
        delay = initialDelay;
        controller.add(value);
      },
      onError: (Object error) {
        stallTimer?.cancel();
        onError?.call(error);
        sub?.cancel();
        sub = null;
        timer = Timer(delay, subscribe);
        final doubled = delay * 2;
        delay = doubled > maxDelay ? maxDelay : doubled;
      },
      cancelOnError: false,
    );
  }

  controller = StreamController<T>(
    onListen: subscribe,
    onCancel: () {
      timer?.cancel();
      stallTimer?.cancel();
      return sub?.cancel();
    },
  );
  return controller.stream;
}
