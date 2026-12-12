import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/setup/taste_quiz.dart';
import '../providers/app_locale_provider.dart';
import 'app_locale.dart';

/// 「好みから設定を作る」の文言（2026-12-10）。日本語・英語（en-GB）・フランス語。
/// 設定の名前は出さず、好みの言葉で聞く。選択肢の並びは、[TasteChoice]ごとの列挙の並びと同じ。
String _jaPackName(int n) => 'パック$n';
String _jaPackOverwrite(String name) => '「$name」を、今の設定で上書きしますか。';
String _enPackName(int n) => 'Pack $n';
String _enPackOverwrite(String name) =>
    'Overwrite “$name” with the current settings?';
String _frPackName(int n) => 'Pack $n';
String _frPackOverwrite(String name) =>
    'Remplacer « $name » par les réglages actuels ?';

class TasteQuizStrings {
  const TasteQuizStrings({
    required this.screenTitle,
    required this.back,
    required this.next,
    required this.skip,
    required this.neutral,
    required this.titles,
    required this.hints,
    required this.options,
    required this.typefaceKiwamiHint,
    required this.textSizeSkipNote,
    required this.resultTitle,
    required this.resultHint,
    required this.resultEmpty,
    required this.resultFooter,
    required this.applying,
    required this.keep,
    required this.redo,
    required this.entryTitle,
    required this.entrySubtitle,
    required this.packsTitle,
    required this.packEmpty,
    required this.packDefaultName,
    required this.packSave,
    required this.packRename,
    required this.packDelete,
    required this.packOverwrite,
    required this.packRenameTitle,
    required this.layout,
  });

  final String screenTitle;
  final String back;
  final String next;
  final String skip;

  /// 全ての質問に置く「どちらでもない」。選ぶと、その設定は今の値のまま。
  final String neutral;

  final Map<TasteStep, String> titles;

  /// 質問の下に置く1行。この答えが効く設定と、後で変えられる場所。
  final Map<TasteStep, String> hints;

  final Map<TasteChoice, List<String>> options;

  /// 極みの人にだけ、書体の質問へ足す1行。
  final String typefaceKiwamiHint;

  /// 文字の大きさの質問の、補足。
  final String textSizeSkipNote;

  final String resultTitle;
  final String resultHint;
  final String resultEmpty;
  final String resultFooter;
  final String applying;
  final String keep;
  final String redo;

  /// 設定の入口。
  final String entryTitle;
  final String entrySubtitle;

  /// UIパック（2026-12-10）。
  final String packsTitle;
  final String packEmpty;
  final String Function(int number) packDefaultName;
  final String packSave;
  final String packRename;
  final String packDelete;
  final String Function(String name) packOverwrite;
  final String packRenameTitle;

  /// パックの「配置を決める」の文言（2026-12-10）。
  final Map<String, String> layout;

  String progress(int current, int total) => '$current / $total';

  // 矢印の手前で改行し、矢印から先を次の行に出す（2026-12-10、ユーザー指示。最初は矢印の後ろで
  // 改行していて、「矢印から先」の指示と違っていた）。
  String reasonLine(String question, String answer) => '$question\n→ $answer';

  static const japanese = TasteQuizStrings(
    screenTitle: '好みから設定を作る',
    back: '戻る',
    next: '次へ',
    skip: '質問をやめる',
    neutral: 'どちらでもない',
    titles: {
      TasteStep.feel: 'どんな手触りが好きですか',
      TasteStep.brightness: '明るさは、どれが落ち着きますか',
      TasteStep.depth: '暗さの深さは',
      TasteStep.lively: '画面の賑やかさは',
      TasteStep.hue: '好きな色の系統は',
      TasteStep.intensity: '色の強さは',
      TasteStep.textColor: '文字の色の雰囲気は',
      TasteStep.textSize: '文字の大きさは',
      TasteStep.typeface: '書体の雰囲気は',
      TasteStep.chat: 'メッセージの並びは',
      TasteStep.layout: '端末は、どちらの手で持つことが多いですか',
      TasteStep.topics: '同じ人と話す時に、話題ごとにスペースを分けたいですか',
      TasteStep.tint: '背景に色味を足しますか',
    },
    hints: {
      TasteStep.feel: '画面全体の質感を決めます。後から、設定>アプリケーションで変えられます。',
      TasteStep.brightness: '明るい画面か、暗い画面かを決めます。後から、設定>アプリケーションで変えられます。',
      TasteStep.depth: '暗い画面の色合いを決めます。後から、設定>アプリケーションで変えられます。',
      TasteStep.lively: '背景の粒子、選択の動き、画面遷移を決めます。後から、設定>アプリケーションで変えられます。',
      TasteStep.hue: 'アクセントカラーの系統を決めます。後から、設定>アプリケーションで変えられます。',
      TasteStep.intensity: 'アクセントカラーの強さを決めます。後から、設定>アプリケーションで変えられます。',
      TasteStep.textColor:
          'フォントカラーを決めます。背景に対して読みやすいか、数値で確かめます。後から、設定>アプリケーションで変えられます。',
      TasteStep.textSize: 'バーを動かすと、すぐに反映されます。やめた時は、元の大きさに戻ります。',
      TasteStep.typeface: '書体を決めます。後から、設定>アプリケーションで変えられます。',
      TasteStep.chat: 'メッセージを並べる向きを決めます。後から、設定>アプリケーションで変えられます。',
      TasteStep.layout: 'メニューチップを寄せる側が決まります。後から、設定>アプリケーションで変えられます。',
      TasteStep.topics:
          '「分けたい」を選ぶと、アイコンの列の隣に、寄合の一覧を並べる形になります。寄合は、会話の設定から作れます。後から、設定>アプリケーションで変えられます。',
      TasteStep.tint: '極みの機能です。アクセントの色相で、落ち着いた背景色を作ります。',
    },
    options: {
      TasteChoice.feel: [
        '透けるやわらかさ',
        'すっきり平ら',
        '太い線の硬さ',
        'モノクロの漫画風',
        '黒板の白い線',
        '紙のへこみ',
        '傾いた面と白い縁',
      ],
      TasteChoice.brightness: ['明るい', '暗い'],
      TasteChoice.depth: ['深い黒', 'やわらかい灰'],
      TasteChoice.lively: ['静か', 'ほどほど', '賑やか'],
      TasteChoice.hue: ['暖かい', '涼しい', '無彩色'],
      TasteChoice.intensity: ['控えめ', 'はっきり'],
      TasteChoice.textColor: ['おまかせ', '背景になじむ', 'くっきり'],
      TasteChoice.typeface: ['丸い', '角ばった', '上品'],
      TasteChoice.chat: ['左右に分ける', '全て左に並べる'],
      TasteChoice.hand: ['右手', '左手', '両手'],
      TasteChoice.list: ['分けたい', '分けない'],
      TasteChoice.tint: ['足す', '足さない'],
    },
    typefaceKiwamiHint: '極みなので、限定フォントから選びます。',
    textSizeSkipNote: '動かさなければ、今の大きさのままです。',
    resultTitle: 'この設定にしました',
    resultHint: '画面の見た目で、確かめてください。気に入らなければ、やり直せます。',
    resultEmpty: 'どの質問も決まらなかったので、設定は変わっていません。',
    resultFooter: '通知音や言語などは、設定から変えられます。',
    applying: '設定しています',
    keep: 'この設定にする',
    redo: 'やり直す',
    entryTitle: '好みから設定を作る',
    entrySubtitle: '質問に答えるだけで、見た目と動きの設定を決めます。何度でも出来ます。',
    packsTitle: 'UIパック',
    packEmpty: '今の設定を保存',
    packDefaultName: _jaPackName,
    packSave: '今の設定を保存',
    packRename: '名前を変える',
    packDelete: '消す',
    packOverwrite: _jaPackOverwrite,
    packRenameTitle: 'パックの名前',
    layout: {
      'menu': '配置を決める',
      'title': '配置を決める',
      'hint': '画面の種類ごとの値を、先に決められます。「変えない」は、適用しても、その端末の値をそのままにします。',
      'narrow': 'スマホ・縦',
      'wide': '広い画面',
      'chip': 'メニューチップの揃え',
      'listVertical': '項目一覧の縦位置',
      'listHorizontal': '項目一覧の左右の揃え',
      'listVerticalWide': '項目一覧の上下の揃え',
      'talks': '語らい一覧の形',
      'keep': '変えない',
      'follow': 'メニューチップに従う',
      'left': '左',
      'center': '中央',
      'right': '右',
      'top': '上',
      'bottom': '下',
      'split': 'アイコンと一覧を分ける',
      'plain': '一覧だけ',
    },
  );

  static const english = TasteQuizStrings(
    screenTitle: 'Set up by taste',
    back: 'Back',
    next: 'Next',
    skip: 'Quit the questions',
    neutral: 'No preference',
    titles: {
      TasteStep.feel: 'What kind of feel do you like?',
      TasteStep.brightness: 'Which brightness feels comfortable?',
      TasteStep.depth: 'How deep should the dark be?',
      TasteStep.lively: 'How lively should the screen be?',
      TasteStep.hue: 'Which colour family do you like?',
      TasteStep.intensity: 'How strong should the colour be?',
      TasteStep.textColor: 'What mood for the text colour?',
      TasteStep.textSize: 'How big should the text be?',
      TasteStep.typeface: 'What mood for the typeface?',
      TasteStep.chat: 'How should messages line up?',
      TasteStep.layout: 'Which hand do you usually hold your device with?',
      TasteStep.topics:
          'When talking with the same person, do you want separate spaces for each topic?',
      TasteStep.tint: 'Add a tint to the background?',
    },
    hints: {
      TasteStep.feel:
          'Sets the overall look and feel. You can change it later in Settings > Application.',
      TasteStep.brightness:
          'Chooses a light or dark screen. You can change it later in Settings > Application.',
      TasteStep.depth:
          'Chooses the shade of the dark screen. You can change it later in Settings > Application.',
      TasteStep.lively:
          'Sets the background particles, the selection motion and the screen transition. You can change them later in Settings > Application.',
      TasteStep.hue:
          'Sets the family of the accent colour. You can change it later in Settings > Application.',
      TasteStep.intensity:
          'Sets the strength of the accent colour. You can change it later in Settings > Application.',
      TasteStep.textColor:
          'Sets the font colour. Its contrast with the background is checked by number. You can change it later in Settings > Application.',
      TasteStep.textSize:
          'Moving the bar takes effect at once. If you leave, the size goes back.',
      TasteStep.typeface:
          'Sets the typeface. You can change it later in Settings > Application.',
      TasteStep.chat:
          'Sets the direction messages line up in. You can change it later in Settings > Application.',
      TasteStep.layout:
          'Decides which side the menu chips sit on. You can change it later in Settings > Application.',
      TasteStep.topics:
          'Choosing "Separate them" lines up the list of rooms beside the column of icons. You can make rooms from the conversation settings. You can change it later in Settings > Application.',
      TasteStep.tint:
          'A Premium feature. Makes a calm background colour from the hue of the accent.',
    },
    options: {
      TasteChoice.feel: [
        'Soft and see-through',
        'Clean and flat',
        'Thick, hard lines',
        'Monochrome manga',
        'White chalk on a board',
        'Pressed into paper',
        'Slanted panels, white outlines',
      ],
      TasteChoice.brightness: ['Light', 'Dark'],
      TasteChoice.depth: ['Deep black', 'Soft grey'],
      TasteChoice.lively: ['Calm', 'Moderate', 'Lively'],
      TasteChoice.hue: ['Warm', 'Cool', 'Neutral'],
      TasteChoice.intensity: ['Muted', 'Bold'],
      TasteChoice.textColor: ['Automatic', 'Blends in', 'Crisp'],
      TasteChoice.typeface: ['Round', 'Angular', 'Elegant'],
      TasteChoice.chat: ['Split left and right', 'All on the left'],
      TasteChoice.hand: ['Right hand', 'Left hand', 'Both hands'],
      TasteChoice.list: ['Separate them', 'Keep them together'],
      TasteChoice.tint: ['Add a tint', 'No tint'],
    },
    typefaceKiwamiHint:
        'As a Premium member, you choose from the exclusive fonts.',
    textSizeSkipNote: 'If you do not move it, the size stays as it is.',
    resultTitle: 'Your settings are in place',
    resultHint:
        'Check them by how the screen looks. If you do not like them, start again.',
    resultEmpty: 'No question was decided, so nothing has changed.',
    resultFooter: 'Sounds, language and more can be changed in Settings.',
    applying: 'Applying your settings',
    keep: 'Keep these settings',
    redo: 'Start again',
    entryTitle: 'Set up by taste',
    entrySubtitle:
        'Answer a few questions to set the look and motion. You can do it as often as you like.',
    packsTitle: 'UI packs',
    packEmpty: 'Save current settings',
    packDefaultName: _enPackName,
    packSave: 'Save current settings here',
    packRename: 'Rename',
    packDelete: 'Delete',
    packOverwrite: _enPackOverwrite,
    packRenameTitle: 'Pack name',
    layout: {
      'menu': 'Set layout',
      'title': 'Layout',
      'hint':
          'Decide the values for each screen type in advance. “Leave unchanged” keeps whatever that device already has.',
      'narrow': 'Phone, portrait',
      'wide': 'Wide screen',
      'chip': 'Menu chip alignment',
      'listVertical': 'Item list position',
      'listHorizontal': 'Item list left / right',
      'listVerticalWide': 'Item list top / bottom',
      'talks': 'Talks list shape',
      'keep': 'Leave unchanged',
      'follow': 'Follow the menu chips',
      'left': 'Left',
      'center': 'Centre',
      'right': 'Right',
      'top': 'Top',
      'bottom': 'Bottom',
      'split': 'Icons beside the list',
      'plain': 'List only',
    },
  );

  static const french = TasteQuizStrings(
    screenTitle: 'Régler selon vos goûts',
    back: 'Retour',
    next: 'Suivant',
    skip: 'Quitter les questions',
    neutral: 'Peu importe',
    titles: {
      TasteStep.feel: 'Quelle sensation préférez-vous ?',
      TasteStep.brightness: 'Quelle luminosité vous convient ?',
      TasteStep.depth: 'Quelle profondeur pour le sombre ?',
      TasteStep.lively: 'Quelle vivacité pour l’écran ?',
      TasteStep.hue: 'Quelle famille de couleurs aimez-vous ?',
      TasteStep.intensity: 'Quelle intensité de couleur ?',
      TasteStep.textColor: 'Quelle ambiance pour la couleur du texte ?',
      TasteStep.textSize: 'Quelle taille de texte ?',
      TasteStep.typeface: 'Quelle ambiance pour la police ?',
      TasteStep.chat: 'Comment aligner les messages ?',
      TasteStep.layout:
          'De quelle main tenez-vous le plus souvent l’appareil ?',
      TasteStep.topics:
          'Avec une même personne, voulez-vous des espaces séparés par sujet ?',
      TasteStep.tint: 'Teinter l’arrière-plan ?',
    },
    hints: {
      TasteStep.feel:
          'Définit l’aspect général. Vous pourrez le changer dans Réglages > Application.',
      TasteStep.brightness:
          'Choisit un écran clair ou sombre. Vous pourrez le changer dans Réglages > Application.',
      TasteStep.depth:
          'Choisit la teinte de l’écran sombre. Vous pourrez la changer dans Réglages > Application.',
      TasteStep.lively:
          'Définit les particules, le mouvement de sélection et les transitions. Vous pourrez les changer dans Réglages > Application.',
      TasteStep.hue:
          'Définit la famille de la couleur d’accent. Vous pourrez la changer dans Réglages > Application.',
      TasteStep.intensity:
          'Définit l’intensité de la couleur d’accent. Vous pourrez la changer dans Réglages > Application.',
      TasteStep.textColor:
          'Définit la couleur du texte. Son contraste avec l’arrière-plan est vérifié par un chiffre. Vous pourrez la changer dans Réglages > Application.',
      TasteStep.textSize:
          'Déplacer la barre s’applique aussitôt. Si vous quittez, la taille revient.',
      TasteStep.typeface:
          'Définit la police. Vous pourrez la changer dans Réglages > Application.',
      TasteStep.chat:
          'Définit le sens d’alignement des messages. Vous pourrez le changer dans Réglages > Application.',
      TasteStep.layout:
          'Détermine le côté où se placent les puces de menu. Vous pourrez le changer dans Réglages > Application.',
      TasteStep.topics:
          'Si vous choisissez « Séparer », la liste des salons s’affiche à côté de la colonne d’icônes. Vous pouvez créer des salons dans les réglages de la conversation. Vous pourrez le changer dans Réglages > Application.',
      TasteStep.tint:
          'Fonction Premium. Crée une couleur d’arrière-plan calme à partir de la teinte de l’accent.',
    },
    options: {
      TasteChoice.feel: [
        'Doux et translucide',
        'Net et plat',
        'Traits épais et durs',
        'Manga monochrome',
        'Craie blanche sur tableau',
        'Creusé dans le papier',
        'Panneaux inclinés, contours blancs',
      ],
      TasteChoice.brightness: ['Clair', 'Sombre'],
      TasteChoice.depth: ['Noir profond', 'Gris doux'],
      TasteChoice.lively: ['Calme', 'Modéré', 'Vivant'],
      TasteChoice.hue: ['Chaud', 'Froid', 'Neutre'],
      TasteChoice.intensity: ['Discret', 'Marqué'],
      TasteChoice.textColor: ['Automatique', 'Fondu dans le fond', 'Net'],
      TasteChoice.typeface: ['Arrondie', 'Anguleuse', 'Élégante'],
      TasteChoice.chat: ['Séparés gauche et droite', 'Tous à gauche'],
      TasteChoice.hand: ['Main droite', 'Main gauche', 'Deux mains'],
      TasteChoice.list: ['Séparer', 'Ne pas séparer'],
      TasteChoice.tint: ['Ajouter une teinte', 'Sans teinte'],
    },
    typefaceKiwamiHint:
        'En tant que membre Premium, vous choisissez parmi les polices exclusives.',
    textSizeSkipNote: 'Si vous ne la bougez pas, la taille reste inchangée.',
    resultTitle: 'Vos réglages sont en place',
    resultHint:
        'Vérifiez-les à l’aspect de l’écran. S’ils ne vous plaisent pas, recommencez.',
    resultEmpty: 'Aucune question n’a été tranchée, rien n’a donc changé.',
    resultFooter:
        'Les sons, la langue et le reste se changent dans les Réglages.',
    applying: 'Application des réglages',
    keep: 'Garder ces réglages',
    redo: 'Recommencer',
    entryTitle: 'Régler selon vos goûts',
    entrySubtitle:
        'Répondez à quelques questions pour régler l’aspect et les mouvements. Autant de fois que vous le voulez.',
    packsTitle: 'Packs d’interface',
    packEmpty: 'Enregistrer les réglages actuels',
    packDefaultName: _frPackName,
    packSave: 'Enregistrer les réglages actuels ici',
    packRename: 'Renommer',
    packDelete: 'Supprimer',
    packOverwrite: _frPackOverwrite,
    packRenameTitle: 'Nom du pack',
    layout: {
      'menu': 'Régler la disposition',
      'title': 'Disposition',
      'hint':
          'Définissez à l’avance les valeurs de chaque type d’écran. « Ne pas modifier » laisse la valeur de l’appareil telle quelle.',
      'narrow': 'Téléphone, portrait',
      'wide': 'Grand écran',
      'chip': 'Alignement des puces de menu',
      'listVertical': 'Position de la liste des éléments',
      'listHorizontal': 'Liste des éléments : gauche / droite',
      'listVerticalWide': 'Liste des éléments : haut / bas',
      'talks': 'Forme de la liste des discussions',
      'keep': 'Ne pas modifier',
      'follow': 'Suivre les puces de menu',
      'left': 'Gauche',
      'center': 'Centre',
      'right': 'Droite',
      'top': 'Haut',
      'bottom': 'Bas',
      'split': 'Icônes à côté de la liste',
      'plain': 'Liste seule',
    },
  );
}

final tasteQuizStringsProvider = Provider<TasteQuizStrings>((ref) {
  return switch (ref.watch(appLocaleProvider)) {
    AppLocale.japanese => TasteQuizStrings.japanese,
    AppLocale.britishEnglish => TasteQuizStrings.english,
    AppLocale.french => TasteQuizStrings.french,
  };
});
