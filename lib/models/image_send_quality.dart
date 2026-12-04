/// 画像の送信品質（2026-12-04）。無料は常に[standard]。極みは[lossless]・[original]も選べる。
enum ImageSendQuality {
  /// 長辺1600px以内のWebP（品質85）に圧縮する。
  standard,

  /// PNGに変換する。画素を1つも変えない（可逆）。大きさの制限は無い。写真は、元のJPEGより
  /// 大きくなる。`compressionType`は`lossless`。
  lossless,

  /// 元のバイト列のまま送る。`compressionType`は`raw`。
  original;

  static ImageSendQuality fromName(String? name) =>
      ImageSendQuality.values.where((q) => q.name == name).firstOrNull ??
      ImageSendQuality.standard;
}
