import kindsJson from "./attachmentKinds.json";

/** 拡張子ごとの添付の分類（2026-12-04）。表は`attachmentKinds.json`で、Dartの
 * `lib/utils/attachment_kind.dart`の表と同じ（食い違いは`test/attachment_kind_test.dart`が検出する）。 */
interface KindEntry {
  id: string;
  label: string;
  extensions: string[];
}

const KINDS = kindsJson.kinds as KindEntry[];

function extensionOf(fileName: string): string {
  const dot = fileName.lastIndexOf(".");
  if (dot === -1 || dot === fileName.length - 1) return "";
  return fileName.slice(dot + 1).toLowerCase();
}

/** ファイル名・MIMEから分類を決める。表に無ければ`other`。 */
export function attachmentKindOf(fileName: string, mimeType = ""): KindEntry {
  const ext = extensionOf(fileName);
  const byExt = KINDS.find((k) => k.extensions.includes(ext));
  if (byExt) return byExt;
  const mime = mimeType.toLowerCase();
  const byMime =
    mime === "application/pdf"
      ? "pdf"
      : mime.startsWith("image/")
      ? "image"
      : mime.startsWith("video/")
      ? "video"
      : mime.startsWith("audio/")
      ? "audio"
      : null;
  return (
    KINDS.find((k) => k.id === byMime) ?? KINDS.find((k) => k.id === "other")!
  );
}

/** 通知の見出し用に、角括弧で囲む。括弧の規則はここだけに置く。 */
export function bracket(label: string): string {
  return `[${label}]`;
}

/** 「分類 ファイル名」。名前が無ければ、見出しだけ。角括弧は付けない
 * （画像・ぺったんと同じ扱いで、サムネイルからは分からないファイル名を主な情報とする為、
 * 2026-12-06）。 */
export function attachmentHeadline(fileName: string, mimeType = ""): string {
  const label = attachmentKindOf(fileName, mimeType).label;
  return fileName === "" ? label : `${label} ${fileName}`;
}
