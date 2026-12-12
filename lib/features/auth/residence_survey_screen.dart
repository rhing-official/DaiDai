import 'package:flutter/material.dart';
import '../../utils/dialog_size.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_locale.dart';
import '../../l10n/prefecture_data.dart';
import '../../l10n/strings.dart';
import '../../models/app_ui_style.dart';
import '../../models/residence.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../providers/app_locale_provider.dart';
import '../../providers/repository_providers.dart';
import '../../widgets/fixed_font_theme.dart';
import '../../widgets/app_dropdown.dart';
import '../../widgets/app_dialog.dart';
import '../../widgets/glass/glass_dialog.dart';
import '../../widgets/clearable_text_field.dart';
import '../../theme/slant/slant_theme.dart';

/// 居住地アンケート画面（2026-10-16追加）。新規登録直後、及びまだ回答していない
/// 住人（既存住人・daidai横丁で先にアカウントだけ作った人の初回ログイン後）に、
/// [AuthGate]が必ず通す。設定＞アカウントの「居住地」からの変更にも使う
/// （[initial]を渡し、[isEditing]を`true`にする）。
///
/// 聞くのは日本の都道府県だけで、任意（2026-12-09に国の選択を廃止）。日本に住んで
/// いない人は「日本以外」を選ぶ。GPSは使わない自己申告で、保存先は本人のみ読める
/// `users/{uid}/private/residence`。
class ResidenceSurveyScreen extends ConsumerStatefulWidget {
  const ResidenceSurveyScreen({
    required this.userId,
    required this.onCompleted,
    this.initial,
    this.isEditing = false,
    this.embedded = false,
    super.key,
  });

  final String userId;

  /// 保存に成功した後に呼ぶ。
  final VoidCallback onCompleted;

  /// 変更時の現在値。
  final Residence? initial;

  /// 設定からの変更時は戻る矢印を出す（初回は回答するまで先へ進めない）。
  final bool isEditing;

  /// 設定タブの中（横に並べた欄・重ねた階層）へ埋め込んで表示する（2026-10-17追加）。
  /// `Scaffold`・`AppBar`・専用のフォントを付けず、見出しも出さない（戻るのは
  /// 設定側の階層の戻る操作＝右スワイプ・戻るボタンに任せる）。
  final bool embedded;

  @override
  ConsumerState<ResidenceSurveyScreen> createState() =>
      _ResidenceSurveyScreenState();
}

class _ResidenceSurveyScreenState extends ConsumerState<ResidenceSurveyScreen> {
  /// 都道府県のISOコード（`JP-13`形式）、「日本以外」の
  /// [Residence.outsideJapanCountryCode]、未選択のnullのいずれか。
  String? _selection;

  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial == null) return;
    // 以前に日本以外の国を保存した人は「日本以外」として扱う。
    _selection = initial.countryCode == 'JP'
        ? initial.prefectureCode
        : Residence.outsideJapanCountryCode;
  }

  Future<void> _pickPrefecture(AppLocale locale) async {
    final picked = await showAppDialog<String>(
      context: context,
      builder: (_) => _PrefecturePickerDialog(locale: locale),
    );
    if (picked == null) return;
    // 空文字は「未選択」に戻す選択。
    setState(() {
      _selection = picked.isEmpty ? null : picked;
      _errorMessage = null;
    });
  }

  Future<void> _submit() async {
    final strings = ref.read(appStringsProvider);
    final outsideJapan = _selection == Residence.outsideJapanCountryCode;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      await ref
          .read(residenceRepositoryProvider)
          .saveResidence(
            widget.userId,
            Residence(
              countryCode: outsideJapan
                  ? Residence.outsideJapanCountryCode
                  : 'JP',
              prefectureCode: outsideJapan ? null : _selection,
            ),
          );
      if (!mounted) return;
      widget.onCompleted();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = strings.residenceSurveySaveFailedTemplate(e);
      });
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final locale = ref.watch(appLocaleProvider);
    final selectionLabel = _selection == Residence.outsideJapanCountryCode
        ? strings.residenceSurveyOutsideJapan
        : prefectureByCode(_selection)?.nameOf(locale) ??
              strings.residenceSurveyNotSelected;
    final body = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // 居住地と一緒に表示言語も選べる（2026-10-17追加）。選ぶとこの画面から
              // 即座にその言語へ切り替わる（以降の画面・設定にも引き継がれる）。
              // 言語は今後増える予定の為、並べる形式ではなくプルダウンにする。
              AppDropdown<AppLocale>(
                key: const ValueKey('residence-language'),
                label: strings.residenceSurveyLanguageLabel,
                value: locale,
                enabled: !_isSubmitting,
                items: [
                  for (final l in AppLocale.values)
                    AppDropdownItem(value: l, label: l.label),
                ],
                onChanged: (value) =>
                    ref.read(appLocaleProvider.notifier).setLocale(value),
              ),
              const SizedBox(height: 16),
              Text(strings.residenceSurveyIntro),
              const SizedBox(height: 8),
              Text(
                strings.residenceSurveyPrivacyNote,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              // 検索欄付きのポップアップで選ぶ。
              InkWell(
                key: const ValueKey('residence-prefecture'),
                onTap: _isSubmitting ? null : () => _pickPrefecture(locale),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: strings.residenceSurveyPrefectureLabel,
                    border: appOutlineInputBorder(context),
                    suffixIcon: const Icon(Icons.arrow_drop_down),
                  ),
                  child: Text(selectionLabel),
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 8),
                Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
              ],
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _isSubmitting ? null : _submit,
                child: _isSubmitting
                    ? const SizedBox.shrink()
                    : Text(strings.residenceSurveySubmitButton),
              ),
            ],
          ),
        ),
      ),
    );
    if (widget.embedded) return body;
    return FixedFontTheme(
      child: Scaffold(
        appBar: AppBar(
          title: Text(strings.residenceSurveyAppBarTitle),
          automaticallyImplyLeading: widget.isEditing,
        ),
        body: body,
      ),
    );
  }
}

/// 都道府県名で絞り込める選択ダイアログ。選んだ都道府県のISOコード（`JP-13`形式）か、
/// 「日本以外」の[Residence.outsideJapanCountryCode]を返す。「未選択」に戻す時は空文字。
class _PrefecturePickerDialog extends ConsumerStatefulWidget {
  const _PrefecturePickerDialog({required this.locale});

  final AppLocale locale;

  @override
  ConsumerState<_PrefecturePickerDialog> createState() =>
      _PrefecturePickerDialogState();
}

class _PrefecturePickerDialogState
    extends ConsumerState<_PrefecturePickerDialog> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final query = _query.trim().toLowerCase();
    // 日本語名・ローマ字のどちらでも絞り込める。
    final filtered = [
      for (final p in prefectures)
        if (query.isEmpty ||
            p.ja.contains(query) ||
            p.en.toLowerCase().contains(query))
          p,
    ];
    final showOutsideJapan = strings.residenceSurveyOutsideJapan
        .toLowerCase()
        .contains(query);
    final isGlass = ref.watch(appUiStyleProvider) == AppUiStyle.glass;
    final title = Text(strings.residenceSurveyPrefectureLabel);
    final content = SizedBox(
      width: 360,
      height: dialogHeightFor(context, 440),
      child: Column(
        children: [
          ClearableTextField(
            autofocus: true,
            decoration: InputDecoration(
              hintText: strings.residenceSurveySearchHint,
              prefixIcon: const Icon(Icons.search),
              border: appOutlineInputBorder(context),
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              children: [
                if (query.isEmpty)
                  ListTile(
                    title: Text(strings.residenceSurveyNotSelected),
                    onTap: () => Navigator.of(context).pop(''),
                  ),
                if (showOutsideJapan)
                  ListTile(
                    title: Text(strings.residenceSurveyOutsideJapan),
                    onTap: () => Navigator.of(
                      context,
                    ).pop(Residence.outsideJapanCountryCode),
                  ),
                for (final p in filtered)
                  ListTile(
                    title: Text(p.nameOf(widget.locale)),
                    onTap: () => Navigator.of(context).pop(p.isoCode),
                  ),
                if (filtered.isEmpty && !showOutsideJapan)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: Text(strings.residenceSurveyNoResults),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    return isGlass
        ? GlassAlertDialog(title: title, content: content)
        : AlertDialog(title: title, content: content);
  }
}
