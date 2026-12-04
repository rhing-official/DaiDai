package jp.rhing.daidai.shortcuts;

import android.content.Context;
import android.content.Intent;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;

import androidx.annotation.NonNull;
import androidx.core.app.Person;
import androidx.core.content.pm.ShortcutInfoCompat;
import androidx.core.content.pm.ShortcutManagerCompat;
import androidx.core.graphics.drawable.IconCompat;

import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/**
 * 会話の通知を、Androidの「会話」の表示（縮小でも、左に送信者の丸いアイコンとアプリ名）にするには、
 * 通知を、長期のショートカットに結び付ける必要がある。通知は背景のisolateで作るため、
 * MainActivityではなく、プラグインにして、どのエンジンからでも呼べるようにしている。
 */
public class DaidaiShortcutsPlugin implements FlutterPlugin, MethodChannel.MethodCallHandler {
    private Context context;
    private MethodChannel channel;

    @Override
    public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
        context = binding.getApplicationContext();
        channel = new MethodChannel(binding.getBinaryMessenger(), "jp.rhing.daidai/shortcuts");
        channel.setMethodCallHandler(this);
    }

    @Override
    public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {
        channel.setMethodCallHandler(null);
        channel = null;
        context = null;
    }

    @Override
    public void onMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        if (!"publish".equals(call.method)) {
            result.notImplemented();
            return;
        }
        try {
            String id = call.argument("id");
            String label = call.argument("label");
            byte[] iconBytes = call.argument("icon");
            if (id == null || label == null || context == null) {
                result.error("bad-args", "id/label required", null);
                return;
            }
            Intent intent = context.getPackageManager().getLaunchIntentForPackage(context.getPackageName());
            if (intent == null) {
                result.error("no-intent", "launch intent not found", null);
                return;
            }
            intent.setAction(Intent.ACTION_VIEW);

            IconCompat icon = null;
            if (iconBytes != null && iconBytes.length > 0) {
                Bitmap bitmap = BitmapFactory.decodeByteArray(iconBytes, 0, iconBytes.length);
                if (bitmap != null) icon = IconCompat.createWithBitmap(bitmap);
            }
            Person.Builder person = new Person.Builder().setName(label).setKey(id);
            if (icon != null) person.setIcon(icon);

            ShortcutInfoCompat.Builder builder = new ShortcutInfoCompat.Builder(context, id)
                    .setShortLabel(label)
                    .setLongLived(true)
                    .setIntent(intent)
                    .setPerson(person.build());
            if (icon != null) builder.setIcon(icon);
            ShortcutManagerCompat.pushDynamicShortcut(context, builder.build());
            result.success(true);
        } catch (Exception e) {
            result.error("publish-failed", String.valueOf(e), null);
        }
    }
}
