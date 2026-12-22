/**
 * 看板のカードの期限通知の判定（2026-12-22）。
 *
 * 毎朝9時（日本時間）に走り、翌日が期限のカードの関係者へ、1回だけ通知する。
 * Firestore・FCMには触れず、判定だけを持つ。呼び出し側（`notifyBoardCardDue`）が、
 * 問い合わせと送信を行う。
 */

const JST_OFFSET_MS = 9 * 60 * 60 * 1000;
const DAY_MS = 24 * 60 * 60 * 1000;

/** 範囲は、始まりを含み、終わりを含まない。単位はepoch ms。 */
export interface DueWindow {
  startMs: number;
  endMs: number;
}

/**
 * 実行した時刻から見て、日本時間の「明日」の範囲を返す。
 * 9時に走ったなら、期限が翌日の0時以上、翌々日の0時未満のカードが対象になる。
 */
export function jstTomorrowWindow(now: Date): DueWindow {
  const nowMs = now.getTime();
  // 日本時間の今日の0時（epoch ms）。
  const todayStartMs =
    Math.floor((nowMs + JST_OFFSET_MS) / DAY_MS) * DAY_MS - JST_OFFSET_MS;
  return {
    startMs: todayStartMs + DAY_MS,
    endMs: todayStartMs + 2 * DAY_MS,
  };
}

export interface DueCard {
  /** 期限（epoch ms）。無ければnull。 */
  dueAtMs: number | null;
  done: boolean;
  /** 通知済みの期限（epoch ms）。無ければnull。 */
  dueNotifiedForMs: number | null;
}

/** このカードを、今回通知するか。期限が範囲に入り、未完了で、同じ期限を通知済みでない時。 */
export function shouldNotifyDue(card: DueCard, window: DueWindow): boolean {
  if (card.done) return false;
  if (card.dueAtMs === null) return false;
  if (card.dueAtMs < window.startMs || card.dueAtMs >= window.endMs) {
    return false;
  }
  // 期限を付け直した時は、値が変わるので、もう一度通知される。
  return card.dueNotifiedForMs !== card.dueAtMs;
}

/**
 * 期限の通知の宛先。談論のメンバーである担当者がいれば、担当者だけ。いなければ、
 * カードの作成者と、返信した人のうち、談論のメンバーである人。
 * システムの送信者（`system:`）とBOT（`bot:`）は除く。重複は除き、最初の並びを保つ。
 */
export function dueRecipients(params: {
  createdBy: string;
  replySenderIds: string[];
  boardMemberIds: string[];
  assigneeIds?: string[];
}): string[] {
  const members = new Set(params.boardMemberIds);
  const assignees = uniqueMembers(params.assigneeIds ?? [], members);
  if (assignees.length > 0) return assignees;
  return uniqueMembers([params.createdBy, ...params.replySenderIds], members);
}

/**
 * 担当に選ばれた人。前回の担当者に居ず、今回に居る人で、談論のメンバーに限る。
 * 変えた本人（`assignedBy`）は、自分で選んだので除く。
 */
export function newlyAssigned(params: {
  before: string[];
  after: string[];
  assignedBy: string | null;
  boardMemberIds: string[];
}): string[] {
  const before = new Set(params.before);
  const members = new Set(params.boardMemberIds);
  return uniqueMembers(params.after, members).filter(
    (id) => !before.has(id) && id !== params.assignedBy,
  );
}

function uniqueMembers(ids: string[], members: Set<string>): string[] {
  const seen = new Set<string>();
  const result: string[] = [];
  for (const id of ids) {
    if (id === "" || id.startsWith("system:") || id.startsWith("bot:")) {
      continue;
    }
    if (!members.has(id) || seen.has(id)) continue;
    seen.add(id);
    result.push(id);
  }
  return result;
}

/** 割り当ての通知の本文。 */
export function assignedNotificationBody(cardTitle: string): string {
  const title = cardTitle.trim();
  return title === ""
    ? "カードの担当になりました"
    : `『${title}』の担当になりました`;
}

/** 通知の本文。題はカードの題。期限の時刻は、日本時間の「M/D HH:mm」。 */
export function dueNotificationBody(cardTitle: string, dueAtMs: number): string {
  const jst = new Date(dueAtMs + JST_OFFSET_MS);
  const hh = String(jst.getUTCHours()).padStart(2, "0");
  const mm = String(jst.getUTCMinutes()).padStart(2, "0");
  const title = cardTitle.trim();
  if (title === "") return `カードの期限が明日 ${hh}:${mm} です`;
  return `『${title}』は明日 ${hh}:${mm} が期限です`;
}
