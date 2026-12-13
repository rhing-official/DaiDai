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
}) {
  late final StreamController<T> controller;
  StreamSubscription<T>? sub;
  Timer? timer;
  var delay = initialDelay;

  void subscribe() {
    sub = source().listen(
      (value) {
        delay = initialDelay;
        controller.add(value);
      },
      onError: (Object error) {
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
      return sub?.cancel();
    },
  );
  return controller.stream;
}
