import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/strings.dart';
import '../../providers/account_switcher_providers.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/auth_repository.dart';
import '../../services/app_functions.dart';
import '../../utils/apple_sign_in.dart';
import '../../utils/fullwidth_digits_formatter.dart';
import '../../utils/totp_clipboard_autofill.dart';
import '../../utils/web_redirect_sign_in.dart';
import '../../utils/platform_info.dart';
import '../../widgets/branded_block_button.dart';
import '../../widgets/fixed_font_theme.dart';
import '../../widgets/apple_sign_in_button.dart';
import '../../widgets/google_sign_in_button.dart';
import 'passkey_create_warning_dialog.dart';
import 'passkey_sign_in_dialog.dart';
import 'qr_login_dialog.dart';
import 'qr_login_panel.dart';
import 'saved_accounts_sign_in.dart';
import 'restore_original_account.dart';
import 'scan_qr_login_dialog.dart';
import '../../widgets/clearable_text_field.dart';
import '../../theme/slant/slant_theme.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({this.popup = false, super.key});

  /// trueなら、全画面ではなく中央のポップアップ（カード）で出す。アカウントの追加の途中
  /// （別のアカウントにログインして保存する間）に使う（2026-11-11）。
  final bool popup;

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen>
    with TotpClipboardAutofill<SignInScreen> {
  bool _isSigningIn = false;

  /// 追加をやめて元のアカウントへ戻している間（操作を止める）。
  bool _restoring = false;
  String? _errorMessage;

  /// Google/Appleでのサインインが2段階認証を要求してきた場合にセットされる
  /// （2026-08-09追加）。セットされている間は通常のログインボタンではなく
  /// コード入力画面を表示する。
  MultiFactorResolver? _resolver;
  final _codeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (useWebRedirectSignIn) _receiveRedirectResult();
    _prefetchPasskeyChallenge();
  }

  /// 「パスキーでログイン」を押した時にサーバーの返事を待たずにパスワード
  /// マネージャーの候補を出せるよう、チャレンジを先に取っておく（2026-11-17、
  /// Webのみ。ダイアログの自動表示がWebだけのため）。
  void _prefetchPasskeyChallenge() {
    if (!kIsWeb || !isPasskeyCapablePlatform) return;
    try {
      unawaited(
        ref
            .read(authRepositoryProvider)
            .prefetchDiscoverablePasskeyChallenge()
            .catchError((_) {}),
      );
    } catch (_) {
      // 先取りは最適化のため、失敗してもログイン自体には影響させない。
    }
  }

  /// 停止中のアカウントは、Firebase Authが無効化されていてログイン自体が拒否される
  /// （`user-disabled`、2026-11-21。サーバー側でも停止を効かせるため）。通常の失敗の
  /// 文言ではなく、停止中であることを伝える。
  String _signInErrorText(Strings strings, Object e) {
    if (e is FirebaseAuthException && e.code == 'user-disabled') {
      return '${strings.accountSuspendedTitle}\n${strings.accountSuspendedMessage}';
    }
    return strings.signInFailedTemplate(e);
  }

  /// Googleのリダイレクトから戻ってきた時の、2段階認証の要求・失敗を受け取る
  /// （成功は認証状態に反映済みで、この画面は閉じられる、2026-11-14）。
  Future<void> _receiveRedirectResult() async {
    try {
      await awaitWebRedirectResult();
    } on FirebaseAuthMultiFactorException catch (e) {
      if (!mounted) return;
      setState(() => _resolver = e.resolver);
      checkTotpClipboard();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = _signInErrorText(ref.read(appStringsProvider), e);
      });
    }
  }

  @override
  TextEditingController get totpCodeController => _codeController;

  @override
  bool get totpAutofillActive => _resolver != null && !_isSigningIn;

  @override
  void onTotpAutofilled(String code) =>
      _confirmTwoFactorCode(ref.read(appStringsProvider));

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  /// [isPasskey]はパスキー作成（`registerWithPasskey`）の呼び出し時だけtrueにする。
  /// Google・Appleのサインインもこの関数を共用しており、Firebase/AppFunctions以外の
  /// 例外を一律「パスキーを作れませんでした」と表示していた為、Googleでの失敗が
  /// パスキーのバグに見えてしまっていた（2026-11-22修正）。
  Future<void> _signIn(
    Future<dynamic> Function(AuthRepository) signIn, {
    bool isPasskey = false,
  }) async {
    setState(() {
      _isSigningIn = true;
      _errorMessage = null;
    });
    try {
      // Webの本番ドメインは、Google・Appleのログインを同じタブのリダイレクトで行い、戻ると
      // ページが読み込み直される。アカウントの追加の途中なら、それは「追加の途中で終わった
      // 起動」ではなく追加の続きだと、先に印を付けて伝える。印が無いと、戻った時に追加元の
      // アカウントへ自動で戻されて、追加できなかった（2026-11-24）。
      if (useWebRedirectSignIn && !isPasskey) {
        try {
          await ref.read(accountSwitcherProvider).markAddContinues();
        } on Object {
          // 印が付かなくても、ログイン自体は続ける。
        }
      }
      await signIn(ref.read(authRepositoryProvider));
    } on FirebaseAuthMultiFactorException catch (e) {
      setState(() {
        _resolver = e.resolver;
      });
    } on PasskeyRegistrationCancelled {
      // パスキーの作成を中断した（提案・セキュリティキーを断った）。エラーは出さず、
      // ログイン画面に残る（2026-11-15）。
    } catch (e) {
      final strings = ref.read(appStringsProvider);
      setState(() {
        // 例外の中身（`Instance of ...`）をそのまま出さない。メッセージを持つ例外だけ渡す。
        _errorMessage =
            (e is FirebaseAuthException || e is AppFunctionsException)
            ? _signInErrorText(strings, e)
            : isPasskey
            ? strings.passkeyCreateFailed
            : strings.signInFailedTemplate(e);
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSigningIn = false;
        });
        // 2段階認証の入力欄が出た直後に、クリップボードの6桁を確認する。
        if (_resolver != null) checkTotpClipboard();
      }
    }
  }

  Future<void> _confirmTwoFactorCode(Strings strings) async {
    final resolver = _resolver;
    if (resolver == null) return;
    setState(() {
      _isSigningIn = true;
      _errorMessage = null;
    });
    try {
      final assertion = await TotpMultiFactorGenerator.getAssertionForSignIn(
        resolver.hints.first.uid,
        _codeController.text.trim(),
      );
      await resolver.resolveSignIn(assertion);
    } on FirebaseAuthException catch (e) {
      setState(() {
        _errorMessage = e.code == 'invalid-verification-code'
            ? strings.twoFactorInvalidCodeError
            : e.code == 'user-disabled'
            ? _signInErrorText(strings, e)
            : strings.signInFailedTemplate(e.message ?? e.code);
      });
    } finally {
      if (mounted) {
        setState(() => _isSigningIn = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final resolver = _resolver;
    if (widget.popup) return _buildPopup(context, colorScheme, strings);
    return FixedFontTheme(
      child: Scaffold(
        body: Center(
          child: SingleChildScrollView(
            child: LayoutBuilder(
              builder: (context, constraints) {
                // コンピューターで幅が十分あれば、左に他のログイン方法を縦に並べ、
                // 右にQRコードを表示する2列にする（2026-11-06）。
                final twoColumn =
                    resolver == null &&
                    classifyDevice(context) == DeviceClass.computer &&
                    constraints.maxWidth >= 760;
                if (twoColumn) {
                  return _buildComputerLayout(context, colorScheme, strings);
                }
                return ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: resolver != null
                          ? _buildTwoFactorChallenge(strings)
                          : _buildSignInButtons(context, colorScheme),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  /// アカウントの追加の途中のログイン（2026-11-11）。今のアカウントはサインアウト済みで
  /// 背後に見せる画面が無いため、暗い背景の上に中央のカードを出す。×で追加をやめる。
  Widget _buildPopup(
    BuildContext context,
    ColorScheme colorScheme,
    Strings strings,
  ) {
    return FixedFontTheme(
      child: Scaffold(
        backgroundColor: Colors.black54,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Material(
                color: colorScheme.surfaceContainerHigh,
                shape: appRoundShape(context, BorderRadius.circular(24)),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    AbsorbPointer(
                      absorbing: _restoring,
                      child: Opacity(
                        opacity: _restoring ? 0.4 : 1,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                strings.switchAccountsAddingBanner,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 24),
                              ..._resolver != null
                                  ? _buildTwoFactorChallenge(strings)
                                  : _buildSignInButtons(
                                      context,
                                      colorScheme,
                                      compact: true,
                                    ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: IconButton(
                        tooltip: strings.switchAccountsCancelAdd,
                        icon: const Icon(Icons.close),
                        // 追加をやめて、元のアカウントへ戻す（2026-11-14）。
                        onPressed: _restoring
                            ? null
                            : () async {
                                setState(() => _restoring = true);
                                await restoreOriginalAccount(context, ref);
                                if (mounted) setState(() => _restoring = false);
                              },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// コンピューター用の2列レイアウト。左: ロゴと他のログイン方法（縦並び）、右: QRコード。
  Widget _buildComputerLayout(
    BuildContext context,
    ColorScheme colorScheme,
    Strings strings,
  ) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 820),
      child: Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(40),
        decoration: appBoxDecoration(
          context,
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colorScheme.outlineVariant),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: _buildSignInButtons(
                  context,
                  colorScheme,
                  showQrButton: false,
                ),
              ),
            ),
            const SizedBox(width: 24),
            Container(width: 1, height: 360, color: colorScheme.outlineVariant),
            const SizedBox(width: 24),
            SizedBox(
              width: 280,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const QrLoginPanel(autoRefresh: true, showDescription: false),
                  const SizedBox(height: 20),
                  Text(
                    strings.qrLoginDialogTitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    strings.qrLoginComputerDescription,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildTwoFactorChallenge(Strings strings) {
    return [
      Text(
        strings.twoFactorChallengeTitle,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      Text(strings.twoFactorChallengeDescription),
      const SizedBox(height: 24),
      if (_errorMessage != null) ...[
        Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
        const SizedBox(height: 16),
      ],
      ClearableTextField(
        controller: _codeController,
        keyboardType: TextInputType.number,
        inputFormatters: const [FullwidthDigitsInputFormatter()],
        maxLength: 6,
        decoration: InputDecoration(labelText: strings.twoFactorCodeLabel),
        onSubmitted: _isSigningIn
            ? null
            : (_) => _confirmTwoFactorCode(strings),
      ),
      const SizedBox(height: 8),
      ElevatedButton(
        onPressed: _isSigningIn ? null : () => _confirmTwoFactorCode(strings),
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        ),
        child: _isSigningIn
            ? const SizedBox.shrink()
            : Text(strings.twoFactorChallengeConfirmButton),
      ),
    ];
  }

  List<Widget> _buildSignInButtons(
    BuildContext context,
    ColorScheme colorScheme, {
    bool showQrButton = true,
    bool compact = false,
  }) {
    final strings = ref.watch(appStringsProvider);
    return [
      // 追加の途中のポップアップ（[compact]）は、ロゴ・キャッチコピー・保存済みアカウントを
      // 出さない（保存済みは既に切り替えられる）。
      if (!compact) ...[
        // アプリアイコン（2026-12-01）。白背景の完成版を角丸で切り抜く。影は使わない。
        appClipRRect(
          context,
          borderRadius: BorderRadius.circular(22),
          child: Image.asset(
            'assets/branding/app_icon_source.png',
            width: 96,
            height: 96,
            cacheWidth: 192,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'DaiDai',
          style: TextStyle(
            fontSize: 40,
            fontWeight: FontWeight.bold,
            color: colorScheme.primary,
          ),
        ),
        const SizedBox(height: 8),
        Text(strings.signInTagline),
        const SizedBox(height: 32),
        const SavedAccountsSignIn(),
      ],
      if (_errorMessage != null) ...[
        Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
        const SizedBox(height: 16),
      ],
      GoogleSignInButton(
        loading: _isSigningIn,
        onPressed: () => _signIn((repo) => repo.signInWithGoogle()),
      ),
      // Appleでのログインは、Apple Developer側のService ID/キーの設定とFirebaseの
      // Appleプロバイダの設定が済むまで実際には使えない為、`kAppleSignInEnabled`が
      // falseの間は非表示にしている（`lib/utils/apple_sign_in.dart`参照）。
      if (kAppleSignInEnabled) ...[
        const SizedBox(height: 12),
        AppleSignInButton(
          loading: _isSigningIn,
          onPressed: () => _signIn((repo) => repo.signInWithApple()),
        ),
      ],
      // Rhing Seed＋パスキー（WebAuthn）でのログイン・新規アカウント作成
      // （2026-09-16追加）。Linuxはパスキー非対応のため導線ごと出さない
      // （`isPasskeyCapablePlatform`参照、当面Google/Appleログインのみ）。
      // パスキーのボタンはGoogleのすぐ下に置く（2026-11-06）。
      if (isPasskeyCapablePlatform) ...[
        const SizedBox(height: 12),
        BrandedBlockButton(
          onPressed: _isSigningIn
              ? null
              : () => PasskeySignInDialog.show(context),
          icon: const Icon(Icons.key),
          label: strings.passkeySignInButton,
        ),
      ],
      if (showQrButton) ...[
        const SizedBox(height: 12),
        BrandedBlockButton(
          onPressed: () async {
            final scan = await QrLoginDialog.show(context);
            if (scan && context.mounted) {
              await startScanQrLogin(context, strings, skipInstruction: true);
            }
          },
          icon: const Icon(Icons.qr_code_scanner),
          label: strings.qrLoginDialogTitle,
        ),
      ],
      if (isPasskeyCapablePlatform) ...[
        const SizedBox(height: 20),
        const Divider(),
        const SizedBox(height: 8),
        // 「パスキーを紛失した」の復旧リンク（秘密の質問）は、2026-11-18に廃止した。
        // パスキーを失うと入れなくなる事実を、アカウントを作る前に伝える。
        TextButton(
          onPressed: _isSigningIn
              ? null
              : () async {
                  final ok = await PasskeyCreateWarningDialog.show(context);
                  if (!ok || !mounted) return;
                  await _signIn(
                    (repo) => repo.registerWithPasskey(),
                    isPasskey: true,
                  );
                },
          child: Text(strings.passkeyCreateAccountButton),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            strings.passkeyCreateAccountNote,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    ];
  }
}
