import 'package:flutter/material.dart';
import '../../utils/dialog_size.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_locale.dart';
import '../../l10n/country_data.dart';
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

/// 居住地アンケート画面（2026-10-16追加）。新規登録直後、及びまだ回答していない
/// 住人（既存住人・daidai横丁で先にアカウントだけ作った人の初回ログイン後）に、
/// [AuthGate]が必ず通す。設定＞アカウントの「居住地」からの変更にも使う
/// （[initial]を渡し、[isEditing]を`true`にする）。
///
/// 国は必須。日本を選んだ場合のみ都道府県、国内に時差が複数ある国を選んだ場合のみ
/// タイムゾーンを任意で聞く。GPSは使わない自己申告で、保存先は本人のみ読める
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
  String? _countryCode;
  String? _prefectureCode;
  String? _timeZone;

  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial != null) {
      _countryCode = initial.countryCode;
      _prefectureCode = initial.prefectureCode;
      _timeZone = initial.timeZone;
    } else {
      // 初回の既定は日本（2026-12-01）。変えたい人だけが国を選び直す。
      _countryCode = 'JP';
    }
  }

  Country? get _country => countryByCode(_countryCode);

  Future<void> _pickCountry(AppLocale locale) async {
    final picked = await showAppDialog<String>(
      context: context,
      builder: (_) => _CountryPickerDialog(locale: locale),
    );
    if (picked == null || picked == _countryCode) return;
    setState(() {
      _countryCode = picked;
      // 国が変わったら、前の国に属する都道府県・タイムゾーンは持ち越さない。
      _prefectureCode = null;
      _timeZone = null;
      _errorMessage = null;
    });
  }

  Future<void> _pickPrefecture(AppLocale locale) async {
    final picked = await showAppDialog<String>(
      context: context,
      builder: (_) => _PrefecturePickerDialog(locale: locale),
    );
    if (picked == null) return;
    // 空文字は「未選択」に戻す選択。
    setState(() => _prefectureCode = picked.isEmpty ? null : picked);
  }

  Future<void> _submit() async {
    final strings = ref.read(appStringsProvider);
    final country = _country;
    if (country == null) {
      setState(
        () => _errorMessage = strings.residenceSurveyCountryRequiredError,
      );
      return;
    }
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
              countryCode: country.code,
              prefectureCode: country.code == 'JP' ? _prefectureCode : null,
              timeZone: country.hasMultipleTimeZones ? _timeZone : null,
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
    final country = _country;
    final body = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // 国と一緒に表示言語も選べる（2026-10-17追加）。選ぶとこの画面から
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
              InkWell(
                onTap: _isSubmitting ? null : () => _pickCountry(locale),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: strings.residenceSurveyCountryLabel,
                    border: const OutlineInputBorder(),
                    suffixIcon: const Icon(Icons.arrow_drop_down),
                  ),
                  child: Text(
                    country?.nameOf(locale) ??
                        strings.residenceSurveyCountryPlaceholder,
                  ),
                ),
              ),
              if (country != null && country.code == 'JP') ...[
                const SizedBox(height: 16),
                // 国と同じく、検索欄付きのポップアップで選ぶ。
                InkWell(
                  key: const ValueKey('residence-prefecture'),
                  onTap: _isSubmitting ? null : () => _pickPrefecture(locale),
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: strings.residenceSurveyPrefectureLabel,
                      border: const OutlineInputBorder(),
                      suffixIcon: const Icon(Icons.arrow_drop_down),
                    ),
                    child: Text(
                      prefectures
                              .where((p) => p.isoCode == _prefectureCode)
                              .map((p) => p.nameOf(locale))
                              .firstOrNull ??
                          strings.residenceSurveyNotSelected,
                    ),
                  ),
                ),
              ],
              if (country != null && country.hasMultipleTimeZones) ...[
                const SizedBox(height: 16),
                AppDropdown<String?>(
                  key: ValueKey('residence-timezone-${country.code}'),
                  label: strings.residenceSurveyTimeZoneLabel,
                  placeholder: strings.residenceSurveyNotSelected,
                  value: _timeZone,
                  enabled: !_isSubmitting,
                  items: [
                    AppDropdownItem(
                      value: null,
                      label: strings.residenceSurveyNotSelected,
                    ),
                    for (final tz in country.timeZones)
                      AppDropdownItem(value: tz, label: tz),
                  ],
                  onChanged: (value) => setState(() => _timeZone = value),
                ),
              ],
              if (_errorMessage != null) ...[
                const SizedBox(height: 8),
                Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
              ],
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _isSubmitting || country == null ? null : _submit,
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

/// 国名で絞り込める選択ダイアログ。選んだ国のISOコードを返す。
class _CountryPickerDialog extends ConsumerStatefulWidget {
  const _CountryPickerDialog({required this.locale});

  final AppLocale locale;

  @override
  ConsumerState<_CountryPickerDialog> createState() =>
      _CountryPickerDialogState();
}

class _CountryPickerDialogState extends ConsumerState<_CountryPickerDialog> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final query = _query.trim().toLowerCase();
    // 日本語・英語・表示言語のどの名前でも、コードでも絞り込める。
    final filtered = [
      for (final c in countries)
        if (query.isEmpty ||
            c
                .searchNames(widget.locale)
                .any((name) => name.toLowerCase().contains(query)) ||
            c.code.toLowerCase() == query)
          c,
    ];
    final isGlass = ref.watch(appUiStyleProvider) == AppUiStyle.glass;
    final title = Text(strings.residenceSurveyCountryLabel);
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
              border: const OutlineInputBorder(),
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: filtered.isEmpty
                ? Center(child: Text(strings.residenceSurveyNoResults))
                : ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final c = filtered[index];
                      return ListTile(
                        title: Text(c.nameOf(widget.locale)),
                        onTap: () => Navigator.of(context).pop(c.code),
                      );
                    },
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

/// 都道府県名で絞り込める選択ダイアログ（国の選択と同じ作り）。選んだ都道府県のISOコード
/// （`JP-13`形式）を返し、「未選択」に戻す時は空文字を返す。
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
              border: const OutlineInputBorder(),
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
                for (final p in filtered)
                  ListTile(
                    title: Text(p.nameOf(widget.locale)),
                    onTap: () => Navigator.of(context).pop(p.isoCode),
                  ),
                if (filtered.isEmpty)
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
