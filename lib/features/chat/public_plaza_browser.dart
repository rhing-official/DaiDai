import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/public_plaza_strings.dart';
import '../../l10n/vocabulary.dart';
import '../../models/app_ui_style.dart';
import '../../models/app_user.dart';
import '../../models/public_plaza.dart';
import '../../providers/app_ui_style_provider.dart';
import '../../providers/repository_providers.dart';
import '../../widgets/app_dialog.dart';
import '../../widgets/app_dropdown.dart';
import '../../widgets/focal_circle_avatar.dart';
import '../../widgets/glass/glass_dialog.dart';
import '../report/report_dialog.dart';
import 'join_group_screen.dart';
import '../../widgets/app_text_context_menu.dart';
import '../../theme/slant/slant_theme.dart';

/// 公開の広場の一覧・検索のポップアップを開く（2026-12-02）。語らいタブの広場の
/// 一覧の見出しから開く。行をタップすると、既存の参加画面（`JoinGroupScreen`、
/// 招待リンクと同じ）が開き、承認制なら申請、自由参加ならその場で参加する。
/// 参加前に見えるのは、`publicPlazas`の要約（名前・説明・アイコン・人数）だけ。
Future<void> showPublicPlazaBrowser(
  BuildContext context, {
  required AppUser currentUser,
  String initialQuery = '',
}) {
  return showAppDialog<void>(
    context: context,
    builder: (_) => PublicPlazaBrowser(
      currentUser: currentUser,
      initialQuery: initialQuery,
    ),
  );
}

class PublicPlazaBrowser extends ConsumerStatefulWidget {
  const PublicPlazaBrowser({
    required this.currentUser,
    this.initialQuery = '',
    super.key,
  });

  final AppUser currentUser;

  /// 開いた時に、検索欄へ入れておく言葉（語らいの検索から来た時、2026-12-04）。
  final String initialQuery;

  @override
  ConsumerState<PublicPlazaBrowser> createState() => _PublicPlazaBrowserState();
}

class _PublicPlazaBrowserState extends ConsumerState<PublicPlazaBrowser> {
  final _searchController = TextEditingController();
  PublicPlazaLanguage? _language;
  PublicPlazaSort _sort = PublicPlazaSort.popular;
  Future<List<PublicPlaza>>? _future;

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.initialQuery;
    _reload();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _future = ref
          .read(groupRepositoryProvider)
          .listPublicPlazas(language: _language, sort: _sort);
    });
  }

  Future<void> _open(PublicPlaza plaza) {
    return showAppDialog<void>(
      context: context,
      builder: (_) => JoinGroupScreen(
        groupId: plaza.groupId,
        asDialog: true,
        currentUser: widget.currentUser,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(publicPlazaStringsProvider);
    final vocab = ref.watch(vocabularyProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final languageItems = <AppDropdownItem<PublicPlazaLanguage?>>[
      AppDropdownItem(value: null, label: strings.languageAll),
      AppDropdownItem(value: PublicPlazaLanguage.ja, label: strings.languageJa),
      AppDropdownItem(value: PublicPlazaLanguage.en, label: strings.languageEn),
      AppDropdownItem(value: PublicPlazaLanguage.fr, label: strings.languageFr),
    ];
    return glassAwareDialog(
      isGlass: ref.watch(appUiStyleProvider) == AppUiStyle.glass,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440, maxHeight: 640),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      strings.browseTitle(vocab.publicPlaza),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: '',
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                contextMenuBuilder: appTextContextMenu,
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: strings.searchHint,
                  prefixIcon: const Icon(Icons.search),
                  border: appOutlineInputBorder(context),
                  isDense: true,
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: AppDropdown<PublicPlazaLanguage?>(
                      label: strings.languageLabel,
                      items: languageItems,
                      value: _language,
                      onChanged: (value) {
                        _language = value;
                        _reload();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  // 2択は1つのボタンで切り替える（`SegmentedButton`は使わない）。
                  OutlinedButton.icon(
                    onPressed: () {
                      _sort = _sort == PublicPlazaSort.popular
                          ? PublicPlazaSort.newest
                          : PublicPlazaSort.popular;
                      _reload();
                    },
                    icon: Icon(
                      _sort == PublicPlazaSort.popular
                          ? Icons.groups_outlined
                          : Icons.schedule,
                    ),
                    label: Text(
                      _sort == PublicPlazaSort.popular
                          ? strings.sortPopular
                          : strings.sortNewest,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: FutureBuilder<List<PublicPlaza>>(
                  future: _future,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(strings.loadFailed),
                            TextButton(
                              onPressed: _reload,
                              child: Text(strings.retry),
                            ),
                          ],
                        ),
                      );
                    }
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final plazas = filterPublicPlazas(
                      snapshot.data ?? const [],
                      _searchController.text,
                    );
                    if (plazas.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            strings.empty(vocab.publicPlaza),
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      );
                    }
                    return ListView.separated(
                      shrinkWrap: true,
                      itemCount: plazas.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 4),
                      itemBuilder: (context, index) => _PlazaTile(
                        plaza: plazas[index],
                        strings: strings,
                        onTap: () => _open(plazas[index]),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlazaTile extends StatelessWidget {
  const _PlazaTile({
    required this.plaza,
    required this.strings,
    required this.onTap,
  });

  final PublicPlaza plaza;
  final PublicPlazaStrings strings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final detail = [
      strings.memberCount(plaza.memberCount),
      plaza.requiresApproval ? strings.approvalRequired : strings.joinFreely,
    ].join('・');
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: FocalCircleAvatar(
        url: plaza.iconUrl,
        focal: plaza.iconFocal,
        foregroundColor: colorScheme.onSurfaceVariant,
        fallback: const Icon(Icons.groups),
      ),
      title: Text(plaza.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (plaza.description.isNotEmpty)
            Text(
              plaza.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          Text(detail, style: TextStyle(color: colorScheme.onSurfaceVariant)),
        ],
      ),
      trailing: IconButton(
        tooltip: '',
        icon: const Icon(Icons.flag_outlined),
        onPressed: () =>
            showReportDialog(context, ReportGroupTarget(plaza.groupId)),
      ),
      onTap: onTap,
    );
  }
}
