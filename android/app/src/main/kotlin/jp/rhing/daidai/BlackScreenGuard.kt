package jp.rhing.daidai

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.os.SystemClock
import android.util.Log
import io.flutter.embedding.engine.FlutterEngine
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * 起動後に画面が真っ黒のまま進まない不具合の、記録と自動復帰（2026-12-06）。
 *
 * 症状: モトローラの背景起動で作られたプロセスの上でアクティビティを前面に出すと、窓だけが出て、
 * Flutterの描画面が現れない。クラッシュもANRも無く、ユーザーが手でアプリを終了するまで直らない。
 *
 * 画面を出してから[WAIT_MS]の間にFlutterの最初のフレームが描かれなければ、次の順で復帰する。
 * 1回目はアクティビティの作り直し、2回目はプロセスごとの再起動。[WINDOW_MS]の間に[MAX_ATTEMPTS]回
 * 試しても直らなければ、繰り返さない。どの段階も、端末の中の記録（[logFile]）に残す。
 */
class BlackScreenGuard(private val activity: Activity) {
    private val handler = Handler(Looper.getMainLooper())
    private var engine: FlutterEngine? = null
    private val check = Runnable { verify() }
    private val prefs by lazy { activity.getSharedPreferences("black_screen_guard", Context.MODE_PRIVATE) }

    fun attach(engine: FlutterEngine?) {
        this.engine = engine
    }

    fun onCreate() {
        note(
            "onCreate processAge=${SystemClock.elapsedRealtime() - Process.getStartElapsedRealtime()}ms " +
                "pid=${Process.myPid()} engine=${engine != null}",
        )
    }

    fun onResume() {
        handler.removeCallbacks(check)
        handler.postDelayed(check, WAIT_MS)
        note("onResume 見張りを開始 ${WAIT_MS}ms")
    }

    fun onPause() {
        handler.removeCallbacks(check)
    }

    fun onDestroy() {
        handler.removeCallbacks(check)
    }

    private fun verify() {
        if (activity.isFinishing || activity.isDestroyed) return
        val displaying = engine?.renderer?.isDisplayingFlutterUi == true
        if (displaying) {
            note("verify OK: Flutterの描画を確認")
            prefs.edit().putInt("attempts", 0).apply()
            return
        }
        val now = System.currentTimeMillis()
        var attempts = prefs.getInt("attempts", 0)
        if (now - prefs.getLong("since", 0L) > WINDOW_MS) attempts = 0
        if (attempts == 0) prefs.edit().putLong("since", now).apply()
        note("verify NG: 黒画面と判断 attempts=$attempts engine=${engine != null}")
        if (attempts >= MAX_ATTEMPTS) {
            note("復帰を諦める: 上限に達した")
            return
        }
        prefs.edit().putInt("attempts", attempts + 1).apply()
        // 直す前に、外から状態（画面・レイヤー）を採る時間を空ける。
        handler.postDelayed({ recover(attempts) }, CAPTURE_MS)
    }

    private fun recover(attempts: Int) {
        if (activity.isFinishing || activity.isDestroyed) return
        if (engine?.renderer?.isDisplayingFlutterUi == true) {
            note("待つ間に描画が始まったので、復帰しない")
            return
        }
        if (attempts == 0) {
            note("復帰1: アクティビティを作り直す")
            activity.recreate()
        } else {
            note("復帰2: プロセスごと再起動する")
            restartProcess(
                activity.packageManager.getLaunchIntentForPackage(activity.packageName),
            )
        }
    }

    private fun restartProcess(base: Intent?) {
        val launch = base?.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK)
        if (launch != null) activity.startActivity(launch)
        handler.postDelayed({ Process.killProcess(Process.myPid()) }, 300)
    }

    /** 画面を離れた時刻を覚える（プロセスの間だけ。保存しない）。 */
    fun onStop() {
        lastStopAt = SystemClock.elapsedRealtime()
    }

    /**
     * 背景に[STALE_MS]以上いたプロセスを前面に戻す時は、背景のエンジンが壊れている恐れがあるため、
     * プロセスを終了して作り直す（予防）。通話中・着信・ロック画面の上・小窓は、対象外（[skip]）。
     * 作り直す場合はtrue。
     */
    fun restartIfStale(skip: Boolean): Boolean {
        val stoppedAt = lastStopAt
        if (stoppedAt == 0L || skip) return false
        val away = SystemClock.elapsedRealtime() - stoppedAt
        if (away < STALE_MS) return false
        note("背景に${away / 1000}秒いたので、プロセスごと作り直す")
        lastStopAt = 0L
        // 新しい画面を起動せず、描画の前に直ちに終了する。システムが、最上位の画面を新しいプロセスで
        // 作り直し、起動のIntent（通知のタップ先など）も引き継ぐ。長く背景にいたプロセスは、
        // メインスレッドが詰まっていて、起動してから終了すると、古い黒い窓が数秒見えるため。
        Process.killProcess(Process.myPid())
        return true
    }

    private fun logFile() = File(activity.filesDir, LOG_NAME)

    private fun note(message: String) {
        Log.w(TAG, message)
        // ファイルへの記録は、デバッグ版だけ（一般の利用者の端末には、記録のファイルを残さない）。
        if ((activity.applicationInfo.flags and android.content.pm.ApplicationInfo.FLAG_DEBUGGABLE) == 0) return
        try {
            val file = logFile()
            if (file.length() > MAX_LOG_BYTES) file.writeText(file.readText().takeLast(MAX_LOG_BYTES / 2))
            val stamp = SimpleDateFormat("MM-dd HH:mm:ss.SSS", Locale.US).format(Date())
            file.appendText("$stamp $message\n")
        } catch (_: Exception) {
        }
    }

    companion object {
        const val TAG = "DaiDaiGuard"
        const val LOG_NAME = "startup_diag.log"
        private const val WAIT_MS = 6000L
        private const val WINDOW_MS = 120_000L
        private const val MAX_ATTEMPTS = 2
        private const val CAPTURE_MS = 5000L
        private const val STALE_MS = Long.MAX_VALUE / 4  // 再現試験の間は、予防再起動を止める（2026-12-07）
        private var lastStopAt = 0L
        private const val MAX_LOG_BYTES = 64 * 1024
    }
}
