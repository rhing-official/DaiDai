import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/strings.dart';
import '../../models/app_user.dart';
import '../../models/note_object.dart';
import '../../models/note_stroke.dart';
import '../../providers/repository_providers.dart';
import '../../utils/color_hex.dart';
import '../../utils/note_export.dart';
import '../../widgets/dialog_keyboard_shortcuts.dart';
import '../../widgets/app_dialog.dart';
import '../../widgets/honeycomb_color_picker.dart';
import '../../widgets/copy_link_row.dart';
import '../../widgets/clearable_text_field.dart';
import '../../widgets/app_text_context_menu.dart';
import '../../theme/slant/slant_theme.dart';

enum _DrawTool { pen, eraser, select, sticky, text }

/// ズーム倍率の範囲（2026-10-10追加。縮小側は2026-11-05に実質無制限へ変更）。
/// 倍率が0や負になると描画が壊れる為、下限は極小の正の値にとどめる。
const kDrawMinZoom = 0.001;
const kDrawMaxZoom = 5.0;

/// ツールバーの＋／−ボタン1回あたりの倍率。
const kDrawZoomStep = 1.25;

double clampDrawZoom(double zoom) =>
    zoom.clamp(kDrawMinZoom, kDrawMaxZoom).toDouble();

/// 焦点（ビューポート内の座標）[focal]が動かないように、倍率を[oldZoom]から
/// [newZoom]へ変えた時のスクロール量を返す。コンテンツ上の同じ点が焦点の下に
/// 残るようにする（ピンチ・Ctrl＋ホイールのズーム用）。
double zoomedScrollOffset({
  required double offset,
  required double focal,
  required double oldZoom,
  required double newZoom,
}) => (offset + focal) * newZoom / oldZoom - focal;

/// jamのキャンバスとツールバー（2026-10-04にドローノートとして追加、2026-12-02に
/// 付箋・テキストを足してjamへ改名）。
///
/// 付箋・テキストは`notes/{noteId}/objects`に1件1ドキュメントで保存し、選択ツールで
/// 移動（離した時に1回だけ上書き）・ダブルクリックで文字の編集・Deleteで削除する。
/// 線の上に付箋が重なるよう、付箋を先に、線を後に描く。
///
/// 以下は、元のドローノートの説明。
///
/// 線は`notes/{noteId}/strokes`に1線1ドキュメントで保存し、他の参加者が描いた
/// 線もライブで反映される（[NoteRepository.watchStrokes]）。消しゴムは線単位で
/// 削除、取り消しは自分が最後に描いた線の削除、やり直しは直前に取り消した線の
/// 再追加。論理幅は[NoteStroke.canvasWidth]固定で画面幅に合わせて拡縮し、
/// 高さは描画範囲に応じて縦に伸びる（縦スクロール、「移動」ツールで操作）。
/// キャンバスの背景は常に白（PNG書き出しと同じ見た目にする為）。
class JamCanvasView extends ConsumerStatefulWidget {
  const JamCanvasView({
    required this.isDm,
    required this.conversationId,
    required this.roomId,
    required this.noteId,
    required this.currentUser,
    required this.foreground,
    required this.background,
    super.key,
  });

  final bool isDm;
  final String conversationId;
  final String roomId;
  final String noteId;
  final AppUser currentUser;

  /// ツールバーのアイコン・文字色と地の色（ノート画面の配色に合わせる）。
  final Color foreground;
  final Color background;

  @override
  ConsumerState<JamCanvasView> createState() => _JamCanvasViewState();
}

class _JamCanvasViewState extends ConsumerState<JamCanvasView>
    with SingleTickerProviderStateMixin {
  /// 線の外接矩形の外側に常に確保する余白（論理座標）。縦横とも、描いた範囲の外へさらに
  /// この分だけ動ける（iOSのメモのように、描き進めるほど領域が広がる、2026-11-05）。
  static const _pad = 1000.0;

  /// 何も描いていない時の基準の領域（論理座標、左上が原点）。
  static const _baseRect = Rect.fromLTWH(
    0,
    0,
    NoteStroke.canvasWidth,
    NoteStroke.canvasWidth,
  );
  static const _maxPointsPerStroke = 4000;
  static const _presetColors = <int>[
    0xFF000000,
    0xFFE53935,
    0xFFEE7800,
    0xFFFDD835,
    0xFF43A047,
    0xFF1E88E5,
    0xFF8E24AA,
    0xFF6D4C41,
  ];

  StreamSubscription<List<NoteStroke>>? _sub;
  StreamSubscription<List<NoteObject>>? _objectsSub;
  List<NoteStroke> _strokes = const [];
  List<NoteObject> _objects = const [];

  /// 削除した付箋・テキスト（サーバーに反映されるまで隠す）。
  final _erasedObjectIds = <String>{};

  /// 選択中の付箋・テキストと、ドラッグ中の移動量（論理座標、ローカルだけ）。
  String? _selectedId;
  String? _dragId;
  Offset _dragStartLogical = Offset.zero;
  final _dragDelta = ValueNotifier<Offset>(Offset.zero);

  /// 付箋ツールで枠をドラッグしている間の矩形（作成前のプレビュー）と、四隅の
  /// ハンドルで大きさを変えている間の矩形。どちらもローカルだけで、離した時に保存する。
  final _liveRect = ValueNotifier<Rect?>(null);
  Offset _createStart = Offset.zero;

  /// 選択ツールで、付箋・テキストの無い所からドラッグを始めた間は、キャンバスを動かす
  /// （移動ツールと統合、2026-12-02）。
  bool _panning = false;
  String? _resizeId;
  int _resizeCorner = 0;
  Rect _resizeBase = Rect.zero;

  /// アプリの設定フォント（日本語を含む）。描画・入力欄・高さの計測で揃える。
  String? get _fontFamily => Theme.of(context).textTheme.bodyMedium?.fontFamily;

  /// 付箋・テキストの上で直接文字を入力している間の状態（2026-12-02、ポップアップ
  /// から変更）。入力欄は、その付箋・テキストの位置に重ねる。
  String? _editingId;
  NoteObject? _editingObject;
  final _editController = TextEditingController();
  final _editFocus = FocusNode(debugLabel: 'jam-edit');

  static const _minStickySide = 48.0;
  static const _minTextWidth = 60.0;
  static const _minTextHeight = 32.0;
  static const _handleHitPx = 16.0;

  /// 離した直後、サーバーの反映が戻るまでの位置（ちらつき防止）。
  final _pendingRects = <String, Rect>{};
  final _focusNode = FocusNode(debugLabel: 'jam-canvas');

  /// ダブルクリック（タップ2回）の判定用。
  String? _lastTapId;
  DateTime _lastTapAt = DateTime.fromMillisecondsSinceEpoch(0);

  /// 付箋ツール・テキストツールで、置く時の色。
  int _stickyColor = 0xFFFFF59D;
  static const _stickyColors = <int>[
    0xFFFFF59D,
    0xFFF8BBD0,
    0xFFC8E6C9,
    0xFFBBDEFB,
    0xFFFFCCBC,
    0xFFE1BEE7,
    0xFFFFFFFF,
    0xFFE0E0E0,
  ];

  /// 付箋・テキストを置く為のタップの判定（ツールを問わず、画面の座標で動きが小さい時だけ）。
  Offset _tapDownLocal = Offset.zero;
  final _scrollController = ScrollController();

  /// スクロールの度に、画面に見えている範囲の描画をやり直す為の通知。
  late final Listenable _scrollRepaint = Listenable.merge([
    _scrollController,
    _hController,
  ]);

  /// 拡大で幅が画面幅を超えた時の横スクロール。`NeverScrollableScrollPhysics`で、
  /// 「移動」ツールのドラッグ・トラックパッドの横スクロール・ピンチの焦点補正だけが
  /// `jumpTo`で動かす（2026-10-10追加）。
  final _hController = ScrollController();

  /// ズーム倍率（1.0＝画面幅フィット、2026-10-10追加、保存・同期しない）。
  double _zoom = 1.0;

  /// ビューポート（スクロール領域）のキーと大きさ。ピンチ・Ctrl＋ホイールの
  /// 焦点（グローバル座標）をビューポート内の座標へ変換するのに使う。
  final _viewportKey = GlobalKey();
  Size _viewportSize = Size.zero;

  /// 押されているポインタ（グローバル座標）。2本になったらピンチを始める。
  final _pointers = <int, Offset>{};
  bool _pinching = false;
  double _pinchStartDistance = 1;
  double _pinchStartZoom = 1;
  double _panZoomStartZoom = 1;

  _DrawTool _tool = _DrawTool.select;
  int _color = 0xFF000000;
  double _width = 5;

  /// 描画中の線（論理座標）。確定するまでFirestoreには書かない。
  final _currentPoints = ValueNotifier<List<Offset>>(const []);
  int? _drawingPointer;

  /// 自分が描いた線のid（取り消し用、新しい順に末尾）と、取り消した線（やり直し用）。
  final _myStrokeIds = <String>[];
  final _redoStack = <NoteStroke>[];
  final _erasedIds = <String>{};

  @override
  void initState() {
    super.initState();
    _editController.addListener(() {
      // 入力中に付箋の高さが伸びる分を、描画へ反映する。
      if (_editingId != null && mounted) setState(() {});
    });
    _editFocus.addListener(() {
      if (!_editFocus.hasFocus) _commitEdit();
    });
    _sub = ref
        .read(noteRepositoryProvider)
        .watchStrokes(
          isDm: widget.isDm,
          conversationId: widget.conversationId,
          roomId: widget.roomId,
          noteId: widget.noteId,
        )
        .listen((strokes) {
          if (!mounted) return;
          setState(() {
            _strokes = strokes;
            final ids = {for (final s in strokes) s.strokeId};
            _erasedIds.removeWhere((id) => !ids.contains(id));
            _myStrokeIds.removeWhere((id) => !ids.contains(id));
          });
        });
    _objectsSub = ref
        .read(noteRepositoryProvider)
        .watchObjects(
          isDm: widget.isDm,
          conversationId: widget.conversationId,
          roomId: widget.roomId,
          noteId: widget.noteId,
        )
        .listen((objects) {
          if (!mounted) return;
          setState(() {
            _objects = sortNoteObjectsForPaint(objects);
            final ids = {for (final o in objects) o.objectId};
            _erasedObjectIds.removeWhere((id) => !ids.contains(id));
            if (_selectedId != null && !ids.contains(_selectedId)) {
              _selectedId = null;
            }
          });
        });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _objectsSub?.cancel();
    _zoomTicker?.dispose();
    _editController.dispose();
    _editFocus.dispose();
    _dragDelta.dispose();
    _liveRect.dispose();
    _focusNode.dispose();
    _scrollController.dispose();
    _hController.dispose();
    _currentPoints.dispose();
    super.dispose();
  }

  List<NoteStroke> get _visibleStrokes => [
    for (final s in _strokes)
      if (!_erasedIds.contains(s.strokeId)) s,
  ];

  /// 表示する付箋・テキスト（削除済みを除き、離した直後の位置を反映する）。
  List<NoteObject> get _visibleObjects {
    final list = [
      for (final o in _objects)
        if (!_erasedObjectIds.contains(o.objectId))
          if (_pendingRects[o.objectId] case final r?)
            o.copyWith(x: r.left, y: r.top, w: r.width, h: r.height)
          else
            o,
    ];
    // 選択中の物は、常に最前面（描画も、当たり判定も）。
    final index = list.indexWhere((o) => o.objectId == _selectedId);
    if (index >= 0 && index != list.length - 1) {
      list.add(list.removeAt(index));
    }
    return list;
  }

  /// 画面に見えている範囲（論理座標）。見えていない線・付箋は描かない（拡大した時に
  /// 全てを描くとカクつく為、2026-12-02）。縁に余白を持たせて、端の描き残しを防ぐ。
  Rect _visibleLogical(double scale, Offset origin) {
    final h = _hController.hasClients ? _hController.offset : 0.0;
    final v = _scrollController.hasClients ? _scrollController.offset : 0.0;
    final margin = 100 / scale;
    return Rect.fromLTWH(
      origin.dx + h / scale - margin,
      origin.dy + v / scale - margin,
      _viewportSize.width / scale + margin * 2,
      _viewportSize.height / scale + margin * 2,
    );
  }

  /// スクロール出来る全領域（論理座標）。基準の領域と全ての線の外接矩形を含み、外側に
  /// [_pad]の余白を足したもの。左・上へ描き進むと左上（原点）が負の側へ広がる。
  Rect _contentBounds() {
    var rect = _baseRect;
    for (final s in _strokes) {
      if (s.pointCount > 0) rect = rect.expandToInclude(s.bounds);
    }
    for (final o in _objects) {
      rect = rect.expandToInclude(o.rect);
    }
    return rect.inflate(_pad);
  }

  /// 前回のレイアウトでの領域の左上（論理座標）。変わったら、見ている位置が動かない
  /// ようにスクロール量を補正する。nullなら初回（原点が画面の左上に来る位置へ送る）。
  Offset? _lastOrigin;

  void _syncScrollToOrigin(Offset origin, double scale) {
    final last = _lastOrigin;
    _lastOrigin = origin;
    if (last == origin) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (last == null) {
        // 初回: 論理座標の原点（0,0）が画面の左上に来る位置へ。
        _jumpClamped(_hController, -origin.dx * scale);
        _jumpClamped(_scrollController, -origin.dy * scale);
        return;
      }
      if (_hController.hasClients) {
        _jumpClamped(
          _hController,
          _hController.offset + (last.dx - origin.dx) * scale,
        );
      }
      if (_scrollController.hasClients) {
        _jumpClamped(
          _scrollController,
          _scrollController.offset + (last.dy - origin.dy) * scale,
        );
      }
    });
  }

  Offset _toLogical(Offset local, double scale, Offset origin) =>
      local / scale + origin;

  /// グローバル座標をビューポート内の座標へ変換する。
  Offset _toViewport(Offset global) {
    final box = _viewportKey.currentContext?.findRenderObject();
    return box is RenderBox ? box.globalToLocal(global) : global;
  }

  void _jumpClamped(ScrollController controller, double target) {
    if (!controller.hasClients) return;
    final position = controller.position;
    controller.jumpTo(
      target.clamp(position.minScrollExtent, position.maxScrollExtent),
    );
  }

  /// 倍率を[target]へ変える。ビューポート内の座標[focal]の下のコンテンツが
  /// 動かないよう、レイアウト更新後のフレームでスクロール量を補正する。
  void _applyZoom(double target, Offset focal) {
    final newZoom = clampDrawZoom(target);
    final oldZoom = _zoom;
    if ((newZoom - oldZoom).abs() < 0.0001) return;
    final h = _hController.hasClients ? _hController.offset : 0.0;
    final v = _scrollController.hasClients ? _scrollController.offset : 0.0;
    // 拡大後のスクロール範囲を、レイアウトを待たずに計算し、スクロール位置を
    // 倍率の変更と同じフレームで動かす（2026-12-02）。以前は、倍率だけが変わった
    // 1フレームを描いた後に位置を補正していた為、拡大のたびに「位置のずれた画面」
    // →「補正後の画面」と2回描かれ、キャンバスが画面より大きい倍率（約30%以上）
    // でカクつきの原因になっていた。
    final scale = _viewportSize.width / NoteStroke.canvasWidth * newZoom;
    final bounds = _contentBounds();
    final maxH = math.max(0.0, bounds.width * scale - _viewportSize.width);
    final maxV = math.max(0.0, bounds.height * scale - _viewportSize.height);
    final newH = zoomedScrollOffset(
      offset: h,
      focal: focal.dx,
      oldZoom: oldZoom,
      newZoom: newZoom,
    ).clamp(0.0, maxH);
    final newV = zoomedScrollOffset(
      offset: v,
      focal: focal.dy,
      oldZoom: oldZoom,
      newZoom: newZoom,
    ).clamp(0.0, maxV);
    if (_hController.hasClients) _hController.jumpTo(newH);
    if (_scrollController.hasClients) _scrollController.jumpTo(newV);
    setState(() => _zoom = newZoom);
  }

  /// ツールバーの＋／−（ビューポートの中心を焦点にする）。
  void _zoomByStep(double factor) => _animateZoom(
    _zoomBase * factor,
    Offset(_viewportSize.width / 2, _viewportSize.height / 2),
  );

  /// ホイール・ボタンの拡縮は、1目盛りで倍率が飛ばないよう、目標の倍率へなめらかに
  /// 近づける（2026-12-02）。連続して回した時は、目標の倍率に掛け合わせていく。
  Ticker? _zoomTicker;
  double _zoomTarget = 1.0;
  Offset _zoomFocal = Offset.zero;
  Duration _lastZoomTick = Duration.zero;

  /// 次の目盛りの基準。アニメーション中は目標の倍率、止まっていれば今の倍率。
  double get _zoomBase =>
      (_zoomTicker?.isActive ?? false) ? _zoomTarget : _zoom;

  void _animateZoom(double target, Offset focal) {
    _zoomTarget = clampDrawZoom(target);
    _zoomFocal = focal;
    final ticker = _zoomTicker ??= createTicker(_onZoomTick);
    if (!ticker.isActive) {
      _lastZoomTick = Duration.zero;
      ticker.start();
    }
  }

  void _stopZoomAnimation() {
    if (_zoomTicker?.isActive ?? false) _zoomTicker!.stop();
  }

  void _onZoomTick(Duration elapsed) {
    var dt = (elapsed - _lastZoomTick).inMicroseconds / 1e6;
    _lastZoomTick = elapsed;
    if (dt <= 0) dt = 1 / 60;
    final ratio = _zoomTarget / _zoom;
    if (math.log(ratio).abs() < 0.003) {
      _stopZoomAnimation();
      _applyZoom(_zoomTarget, _zoomFocal);
      return;
    }
    // 倍率の対数で、指数的に目標へ近づく（時定数は約60ms）。
    final k = 1 - math.exp(-dt / 0.06);
    _applyZoom(_zoom * math.pow(ratio, k), _zoomFocal);
  }

  void _startPinch() {
    // 描画中の線は破棄する（ピンチの1本目の動きを線として残さない）。
    _currentPoints.value = const [];
    _drawingPointer = null;
    _dragId = null;
    _dragDelta.value = Offset.zero;
    _resizeId = null;
    _panning = false;
    _liveRect.value = null;
    final points = _pointers.values.take(2).toList();
    _pinchStartDistance = math.max((points[0] - points[1]).distance, 1);
    _pinchStartZoom = _zoom;
    setState(() => _pinching = true);
  }

  void _updatePinch() {
    _stopZoomAnimation();
    final points = _pointers.values.take(2).toList();
    if (points.length < 2) return;
    final distance = (points[0] - points[1]).distance;
    _applyZoom(
      _pinchStartZoom * distance / _pinchStartDistance,
      _toViewport((points[0] + points[1]) / 2),
    );
  }

  /// ビューポート全体で受ける、ピンチ・「移動」ツールの横ドラッグ用のポインタ
  /// 追跡（ペン/消しゴムの描画は内側の`Listener`が受ける）。
  void _onViewportPointerDown(PointerDownEvent event) {
    _pointers[event.pointer] = event.position;
    if (_pointers.length == 2) _startPinch();
  }

  void _onViewportPointerMove(PointerMoveEvent event) {
    if (!_pointers.containsKey(event.pointer)) return;
    _pointers[event.pointer] = event.position;
    if (_pinching) {
      _updatePinch();
    } else if (_panning && _pointers.length == 1) {
      // 縦横とも自前で動かす（2026-11-05）。標準のドラッグスクロールは、マウスでは
      // 効かない（`ScrollBehavior.dragDevices`にマウスが含まれない）ため、縦も含めて
      // ここで`jumpTo`する。そのため縦の`SingleChildScrollView`は常にユーザー操作を
      // 受け付けない（タッチで二重に動かないように）。
      if (_hController.hasClients) {
        _jumpClamped(_hController, _hController.offset - event.delta.dx);
      }
      if (_scrollController.hasClients) {
        _jumpClamped(
          _scrollController,
          _scrollController.offset - event.delta.dy,
        );
      }
    }
  }

  void _onViewportPointerEnd(PointerEvent event) {
    _pointers.remove(event.pointer);
    _panning = false;
    // 全ての指が離れるまでは描画を再開しない。
    if (_pointers.isEmpty && _pinching) setState(() => _pinching = false);
  }

  void _onViewportSignal(PointerSignalEvent signal) {
    final focal = _toViewport(signal.position);
    if (signal is PointerScaleEvent) {
      // Webでは、トラックパッドのピンチ・Ctrl＋ホイールがこの形で届く。
      _stopZoomAnimation();
      _applyZoom(_zoom * signal.scale, focal);
    } else if (signal is PointerScrollEvent) {
      final keyboard = HardwareKeyboard.instance;
      // マウスホイールで拡大・縮小する（2026-11-05、ユーザー指示。以前はCtrl／Cmd＋
      // ホイールだけが拡縮で、ホイールだけは縦スクロールだった）。ホイールの1目盛りで
      // 約2割変わる。スクロールはShift＋ホイール（縦）に移した。
      if (!keyboard.isShiftPressed) {
        _animateZoom(_zoomBase * math.exp(-signal.scrollDelta.dy / 500), focal);
        return;
      }
      // Shift＋ホイール: ペン/消しゴム中でもスクロール出来る。ブラウザはShift＋ホイールを
      // 横方向（dx）として渡すことがある為、縦・横どちらの値でも縦スクロールに使う。
      final dy = signal.scrollDelta.dy != 0
          ? signal.scrollDelta.dy
          : signal.scrollDelta.dx;
      if (_scrollController.hasClients) {
        _jumpClamped(_scrollController, _scrollController.offset + dy);
      }
    }
  }

  void _onPanZoomStart(PointerPanZoomStartEvent event) {
    _panZoomStartZoom = _zoom;
  }

  void _onPanZoomUpdate(PointerPanZoomUpdateEvent event) {
    // ネイティブ（デスクトップ）のトラックパッドのピンチ。
    _stopZoomAnimation();
    _applyZoom(_panZoomStartZoom * event.scale, _toViewport(event.position));
  }

  void _onPointerDown(PointerDownEvent event, double scale, Offset origin) {
    if (_pinching || _pointers.length >= 2) return;
    if (_drawingPointer != null) return;
    final point = _toLogical(event.localPosition, scale, origin);
    // 入力中の付箋・テキストの上は、入力欄が受ける（ドラッグ等を始めない）。
    if (_editingObject?.rect.contains(point) ?? false) return;
    _drawingPointer = event.pointer;
    _tapDownLocal = event.localPosition;
    switch (_tool) {
      case _DrawTool.pen:
        _currentPoints.value = [point];
      case _DrawTool.eraser:
        _erase(point);
      case _DrawTool.select:
        _focusNode.requestFocus();
        _selectAt(point, scale);
      case _DrawTool.sticky || _DrawTool.text:
        _createStart = point;
        _liveRect.value = null;
    }
  }

  void _onPointerMove(PointerMoveEvent event, double scale, Offset origin) {
    if (_pinching || event.pointer != _drawingPointer) return;
    final point = _toLogical(event.localPosition, scale, origin);
    switch (_tool) {
      case _DrawTool.pen:
        final points = _currentPoints.value;
        if (points.isEmpty || points.length >= _maxPointsPerStroke) return;
        // 近すぎる点は間引く（保存サイズと再描画コストの削減）。
        if ((points.last - point).distance < 1.5) return;
        _currentPoints.value = [...points, point];
      case _DrawTool.eraser:
        _erase(point);
      case _DrawTool.select:
        if (_resizeId != null) {
          _liveRect.value = _resizedRect(point);
        } else if (_dragId != null) {
          _dragDelta.value = point - _dragStartLogical;
        }
      case _DrawTool.sticky || _DrawTool.text:
        if ((event.localPosition - _tapDownLocal).distance >= 8) {
          _liveRect.value = _boxRect(_createStart, point);
        }
    }
  }

  void _onPointerEnd(PointerEvent event, double scale, Offset origin) {
    if (_pinching || event.pointer != _drawingPointer) return;
    _drawingPointer = null;
    final moved = (event.localPosition - _tapDownLocal).distance;
    final isTap = event is PointerUpEvent && moved < 8;
    switch (_tool) {
      case _DrawTool.pen:
        _commitCurrentStroke();
      case _DrawTool.select:
        _finishSelectGesture(isTap: isTap);
      case _DrawTool.sticky || _DrawTool.text:
        _finishCreateBox(
          isTap: isTap,
          end: _toLogical(event.localPosition, scale, origin),
        );
      case _DrawTool.eraser:
        break;
    }
  }

  NoteObject? _objectAt(Offset logical) {
    for (final o in _visibleObjects.reversed) {
      if (o.hitTest(logical)) return o;
    }
    return null;
  }

  /// 選択中の付箋・テキストの四隅（0=左上、1=右上、2=左下、3=右下）のうち、
  /// [logical]に触れているもの。無ければ-1。
  int _handleAt(Offset logical, double scale) {
    final id = _selectedId;
    if (id == null) return -1;
    final o = _visibleObjects.where((o) => o.objectId == id).firstOrNull;
    if (o == null) return -1;
    final r = o.rect;
    final corners = [r.topLeft, r.topRight, r.bottomLeft, r.bottomRight];
    final reach = _handleHitPx / scale;
    for (var i = 0; i < 4; i++) {
      if ((corners[i] - logical).distance <= reach) return i;
    }
    return -1;
  }

  /// 対角の隅を固定し、[point]を動かした隅として、最小サイズを守った矩形を返す。
  Rect _resizedRect(Offset point) {
    final base = _resizeBase;
    final fixed = [
      base.bottomRight,
      base.bottomLeft,
      base.topRight,
      base.topLeft,
    ][_resizeCorner];
    final object = _objects.where((o) => o.objectId == _resizeId).firstOrNull;
    final isSticky = object?.isSticky ?? true;
    final minW = isSticky ? _minStickySide : _minTextWidth;
    var dx = point.dx - fixed.dx;
    var dy = point.dy - fixed.dy;
    if (dx.abs() < minW) dx = dx < 0 ? -minW : minW;
    // 付箋は、文字が縦に収まる高さより低くしない（幅を狭めると、その分だけ高くなる）。
    final minH = isSticky
        ? math.max(
            _minStickySide,
            object == null
                ? 0.0
                : noteObjectContentHeight(
                    object.copyWith(w: dx.abs()),
                    fontFamily: _fontFamily,
                  ),
          )
        : 0.0;
    if (dy.abs() < minH) dy = dy < 0 ? -minH : minH;
    final rect = Rect.fromPoints(fixed, fixed + Offset(dx, dy));
    if (isSticky || object == null) return rect;
    // テキストは幅だけを変え、高さは文字に合わせる。
    final h = measureNoteTextHeight(
      object.text,
      rect.width,
      object.fontSize,
      fontFamily: _fontFamily,
    );
    return Rect.fromLTWH(rect.left, base.top, rect.width, h);
  }

  /// 付箋・テキストを作る時の、ドラッグした枠。最小サイズを守る。
  Rect _boxRect(Offset a, Offset b) {
    final isSticky = _tool == _DrawTool.sticky;
    final minW = isSticky ? _minStickySide : _minTextWidth;
    final minH = isSticky ? _minStickySide : _minTextHeight;
    var dx = b.dx - a.dx;
    var dy = b.dy - a.dy;
    if (dx.abs() < minW) dx = dx < 0 ? -minW : minW;
    if (dy.abs() < minH) dy = dy < 0 ? -minH : minH;
    return Rect.fromPoints(a, a + Offset(dx, dy));
  }

  /// 付箋・テキストツールの確定。ドラッグした枠、タップなら既定の大きさで作り、
  /// そのまま文字の入力へ進む（2026-12-02、ユーザー指示。文字は作った後に入れる）。
  Future<void> _finishCreateBox({
    required bool isTap,
    required Offset end,
  }) async {
    final isSticky = _tool == _DrawTool.sticky;
    final live = _liveRect.value;
    _liveRect.value = null;
    final Rect rect;
    if (!isTap && live != null) {
      rect = live;
    } else if (isSticky) {
      rect = Rect.fromCenter(
        center: end,
        width: NoteObject.defaultStickySize,
        height: NoteObject.defaultStickySize,
      );
    } else {
      rect = Rect.fromLTWH(
        end.dx,
        end.dy,
        NoteObject.defaultTextWidth,
        measureNoteTextHeight(
          '',
          NoteObject.defaultTextWidth,
          NoteObject.defaultTextFontSize,
          fontFamily: _fontFamily,
        ),
      );
    }
    final object = NoteObject(
      objectId: '',
      kind: isSticky ? NoteObject.kindSticky : NoteObject.kindText,
      x: _round(rect.left),
      y: _round(rect.top),
      w: _round(rect.width),
      h: _round(rect.height),
      text: '',
      color: isSticky ? _stickyColor : _color,
      fontSize: isSticky
          ? NoteObject.defaultStickyFontSize
          : NoteObject.defaultTextFontSize,
      authorId: widget.currentUser.userId,
    );
    String id;
    try {
      id = await ref
          .read(noteRepositoryProvider)
          .addObject(
            isDm: widget.isDm,
            conversationId: widget.conversationId,
            roomId: widget.roomId,
            noteId: widget.noteId,
            object: object,
          );
    } catch (e) {
      debugPrint('[note-jam] addObject failed: $e');
      return;
    }
    if (!mounted) return;
    setState(() {
      _tool = _DrawTool.select;
      _selectedId = id;
    });
    _startEditing(object.copyWith(objectId: id));
  }

  void _selectAt(Offset logical, double scale) {
    _panning = false;
    final corner = _handleAt(logical, scale);
    if (corner >= 0) {
      final o = _visibleObjects.firstWhere((o) => o.objectId == _selectedId);
      // 描画側（_ObjectsPainter）が`resizeId`を受け取る為、setStateで作り直す。
      // これが無いと、ドラッグ中に矩形が追従しない。
      setState(() {
        _resizeId = o.objectId;
        _resizeCorner = corner;
        _resizeBase = o.rect;
        _liveRect.value = o.rect;
        _dragId = null;
      });
      return;
    }
    final hit = _objectAt(logical);
    setState(() => _selectedId = hit?.objectId);
    if (hit == null) {
      _dragId = null;
      _panning = true;
      return;
    }
    _dragId = hit.objectId;
    _dragStartLogical = logical;
    _dragDelta.value = Offset.zero;
  }

  Future<void> _finishResize() async {
    final id = _resizeId;
    final rect = _liveRect.value;
    _liveRect.value = null;
    if (id == null || rect == null || rect == _resizeBase) {
      setState(() => _resizeId = null);
      return;
    }
    final r = Rect.fromLTWH(
      _round(rect.left),
      _round(rect.top),
      _round(rect.width),
      _round(rect.height),
    );
    setState(() {
      _resizeId = null;
      _pendingRects[id] = r;
    });
    try {
      await ref
          .read(noteRepositoryProvider)
          .updateObject(
            isDm: widget.isDm,
            conversationId: widget.conversationId,
            roomId: widget.roomId,
            noteId: widget.noteId,
            objectId: id,
            fields: {'x': r.left, 'y': r.top, 'w': r.width, 'h': r.height},
          );
    } catch (e) {
      debugPrint('[note-jam] resize failed: $e');
    }
    if (mounted) setState(() => _pendingRects.remove(id));
  }

  Future<void> _finishSelectGesture({required bool isTap}) async {
    if (_resizeId != null) return _finishResize();
    final id = _dragId;
    final delta = _dragDelta.value;
    _dragId = null;
    _dragDelta.value = Offset.zero;
    if (id == null) return;
    final object = _objects.where((o) => o.objectId == id).firstOrNull;
    if (object == null) return;
    if (isTap || delta.distance < 1) {
      final now = DateTime.now();
      final doubleTap =
          _lastTapId == id &&
          now.difference(_lastTapAt) < const Duration(milliseconds: 400);
      _lastTapId = doubleTap ? null : id;
      _lastTapAt = now;
      if (doubleTap) _startEditing(object);
      return;
    }
    final x = _round(object.x + delta.dx);
    final y = _round(object.y + delta.dy);
    setState(() => _pendingRects[id] = Rect.fromLTWH(x, y, object.w, object.h));
    try {
      await ref
          .read(noteRepositoryProvider)
          .updateObject(
            isDm: widget.isDm,
            conversationId: widget.conversationId,
            roomId: widget.roomId,
            noteId: widget.noteId,
            objectId: id,
            fields: {'x': x, 'y': y},
          );
    } catch (e) {
      debugPrint('[note-jam] updateObject failed: $e');
    }
    if (mounted) setState(() => _pendingRects.remove(id));
  }

  void _startEditing(NoteObject object) {
    _editController.text = object.text;
    _editController.selection = TextSelection.collapsed(
      offset: object.text.length,
    );
    setState(() {
      _editingId = object.objectId;
      _editingObject = object;
      _selectedId = object.objectId;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _editingId == object.objectId) _editFocus.requestFocus();
    });
  }

  /// 入力を確定して保存する（欄の外のタップ・Esc・フォーカスが外れた時）。
  /// テキストが空のままなら、見えない物が残らないよう削除する。付箋は空でも残す。
  Future<void> _commitEdit() async {
    final object = _editingObject;
    if (object == null || _editingId == null) return;
    final text = _editController.text;
    setState(() {
      _editingId = null;
      _editingObject = null;
    });
    final repo = ref.read(noteRepositoryProvider);
    try {
      if (!object.isSticky && text.trim().isEmpty) {
        setState(() {
          _erasedObjectIds.add(object.objectId);
          _selectedId = null;
        });
        await repo.deleteObjects(
          isDm: widget.isDm,
          conversationId: widget.conversationId,
          roomId: widget.roomId,
          noteId: widget.noteId,
          objectIds: [object.objectId],
        );
        return;
      }
      if (text == object.text) return;
      final fields = <String, dynamic>{'text': text};
      if (object.isSticky) {
        // 文字が縦に収まらなければ、高さだけを伸ばす（幅は変えない、縮めもしない）。
        final needed = noteObjectContentHeight(
          object.copyWith(text: text),
          fontFamily: _fontFamily,
        );
        if (needed > object.h) fields['h'] = _round(needed);
      } else {
        fields['h'] = measureNoteTextHeight(
          text,
          object.w,
          object.fontSize,
          fontFamily: _fontFamily,
        );
      }
      await repo.updateObject(
        isDm: widget.isDm,
        conversationId: widget.conversationId,
        roomId: widget.roomId,
        noteId: widget.noteId,
        objectId: object.objectId,
        fields: fields,
      );
    } catch (e) {
      debugPrint('[note-jam] commit text failed: $e');
    }
  }

  /// 入力中の付箋の高さ。枠の高さと、今の文字が収まる高さの大きい方。
  double? _editingHeight() {
    final o = _editingObject;
    if (o == null || !o.isSticky) return null;
    return math.max(
      o.h,
      noteObjectContentHeight(
        o.copyWith(text: _editController.text),
        fontFamily: _fontFamily,
      ),
    );
  }

  /// 付箋・テキストの上に重ねる、文字の入力欄。描画（[paintNoteObject]）と同じ
  /// 文字の大きさ・余白・行間にして、入力中も見た目が変わらないようにする。
  Widget _buildEditor(Strings strings, double scale, Offset origin) {
    final o = _editingObject!;
    final color = o.isSticky ? const Color(0xFF222222) : Color(o.color);
    final style = TextStyle(
      inherit: false,
      fontFamily: _fontFamily,
      textBaseline: TextBaseline.alphabetic,
      color: color,
      fontSize: o.fontSize * scale,
      height: 1.35,
    );
    final pad = (o.isSticky ? 12.0 : 0.0) * scale;
    const none = InputBorder.none;
    // アプリの文字サイズ設定（textScaler）を受けると、描画（拡大縮小なし）と文字の
    // 大きさが変わる為、入力欄では無効にする。
    final field = MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: Focus(
        onKeyEvent: (node, event) {
          if (event is KeyDownEvent &&
              event.logicalKey == LogicalKeyboardKey.escape) {
            _commitEdit();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: TextField(
          contextMenuBuilder: appTextContextMenu,
          controller: _editController,
          focusNode: _editFocus,
          style: style,
          cursorColor: color,
          maxLines: null,
          textAlignVertical: TextAlignVertical.top,
          inputFormatters: [
            LengthLimitingTextInputFormatter(NoteObject.maxTextLength),
          ],
          onTapOutside: (_) => _commitEdit(),
          decoration: InputDecoration(
            isCollapsed: true,
            filled: false,
            border: none,
            enabledBorder: none,
            focusedBorder: none,
            contentPadding: EdgeInsets.all(pad),
            hintText: strings.noteJamTextHint,
            hintStyle: style.copyWith(color: color.withValues(alpha: 0.4)),
          ),
        ),
      ),
    );
    return Positioned(
      left: (o.x - origin.dx) * scale,
      top: (o.y - origin.dy) * scale,
      width: o.w * scale,
      // 付箋は枠の高さ以上で、文字が増えれば下へ伸びる（スクロールしない）。
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: o.isSticky ? o.h * scale : 0),
        child: field,
      ),
    );
  }

  Future<void> _deleteSelected() async {
    final id = _selectedId;
    if (id == null) return;
    setState(() {
      _erasedObjectIds.add(id);
      _selectedId = null;
    });
    try {
      await ref
          .read(noteRepositoryProvider)
          .deleteObjects(
            isDm: widget.isDm,
            conversationId: widget.conversationId,
            roomId: widget.roomId,
            noteId: widget.noteId,
            objectIds: [id],
          );
    } catch (e) {
      debugPrint('[note-jam] deleteObjects failed: $e');
    }
  }

  void _erase(Offset logicalPoint) {
    final hit = <String>[];
    for (final s in _visibleStrokes) {
      if (!s.bounds.inflate(12).contains(logicalPoint)) continue;
      if (s.hitTest(logicalPoint, 10)) hit.add(s.strokeId);
    }
    if (hit.isEmpty) return;
    setState(() => _erasedIds.addAll(hit));
    _deleteStrokes(hit);
  }

  Future<void> _deleteStrokes(List<String> ids) {
    return ref
        .read(noteRepositoryProvider)
        .deleteStrokes(
          isDm: widget.isDm,
          conversationId: widget.conversationId,
          roomId: widget.roomId,
          noteId: widget.noteId,
          strokeIds: ids,
        );
  }

  Future<void> _commitCurrentStroke() async {
    final points = _currentPoints.value;
    _currentPoints.value = const [];
    if (points.isEmpty) return;
    final stroke = NoteStroke(
      strokeId: '',
      points: [
        for (final p in points) ...[_round(p.dx), _round(p.dy)],
      ],
      color: _color,
      width: _width,
      authorId: widget.currentUser.userId,
    );
    _redoStack.clear();
    final id = await _addStroke(stroke);
    if (id != null && mounted) setState(() => _myStrokeIds.add(id));
  }

  double _round(double v) => (v * 10).roundToDouble() / 10;

  Future<String?> _addStroke(NoteStroke stroke) async {
    try {
      return await ref
          .read(noteRepositoryProvider)
          .addStroke(
            isDm: widget.isDm,
            conversationId: widget.conversationId,
            roomId: widget.roomId,
            noteId: widget.noteId,
            stroke: stroke,
          );
    } catch (e) {
      debugPrint('[note-draw] addStroke failed: $e');
      return null;
    }
  }

  Future<void> _undo() async {
    if (_myStrokeIds.isEmpty) return;
    final id = _myStrokeIds.removeLast();
    final stroke = _strokes.where((s) => s.strokeId == id).firstOrNull;
    if (stroke != null) _redoStack.add(stroke);
    setState(() => _erasedIds.add(id));
    await _deleteStrokes([id]);
  }

  Future<void> _redo() async {
    if (_redoStack.isEmpty) return;
    final stroke = _redoStack.removeLast();
    setState(() {});
    final id = await _addStroke(
      NoteStroke(
        strokeId: '',
        points: stroke.points,
        color: stroke.color,
        width: stroke.width,
        authorId: widget.currentUser.userId,
      ),
    );
    if (id != null && mounted) setState(() => _myStrokeIds.add(id));
  }

  /// 全て消去（線と付箋・テキスト）か、線だけの消去か。確認ダイアログの文言で、
  /// 何が消えるかを区別して示す。
  Future<void> _clearAll(Strings strings, {required bool linesOnly}) async {
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (context) => KeyboardAlertDialog(
        content: Text(
          linesOnly
              ? strings.noteDrawClearStrokesConfirm
              : strings.noteDrawClearConfirm,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(strings.noteDrawClearConfirmButton),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final ids = [for (final s in _strokes) s.strokeId];
    final objectIds = linesOnly
        ? <String>[]
        : [for (final o in _objects) o.objectId];
    setState(() {
      _erasedIds.addAll(ids);
      _erasedObjectIds.addAll(objectIds);
      if (!linesOnly) _selectedId = null;
      _myStrokeIds.clear();
      _redoStack.clear();
    });
    await _deleteStrokes(ids);
    if (objectIds.isEmpty) return;
    await ref
        .read(noteRepositoryProvider)
        .deleteObjects(
          isDm: widget.isDm,
          conversationId: widget.conversationId,
          roomId: widget.roomId,
          noteId: widget.noteId,
          objectIds: objectIds,
        );
  }

  Future<void> _pickColor(
    Strings strings, {
    required int current,
    required List<int> presets,
    required ValueChanged<int> onPicked,
  }) async {
    final controller = TextEditingController(
      text: Color(current).toHexString(),
    );
    final picked = await showAppDialog<int>(
      context: context,
      builder: (context) => KeyboardAlertDialog(
        content: SizedBox(
          width: 280,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final c in presets)
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(c),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: appBoxDecoration(
                          context,
                          color: Color(c),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outline,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              ClearableTextField(
                controller: controller,
                decoration: InputDecoration(
                  hintText: strings.noteDrawColorHint,
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      HoneycombColorButton(
                        current: tryParseHexColor(controller.text),
                        onPicked: (picked) =>
                            Navigator.of(context).pop(picked.toARGB32()),
                      ),
                      CopyIconButton(
                        textBuilder: () => hexCopyText(controller.text),
                      ),
                    ],
                  ),
                ),
                onSubmitted: (value) {
                  final parsed = tryParseHexColor(value);
                  if (parsed != null) {
                    Navigator.of(context).pop(parsed.toARGB32());
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
    controller.dispose();
    if (picked != null && mounted) onPicked(picked | 0xFF000000);
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final fg = widget.foreground;
    final selectedBg = fg.withValues(alpha: 0.16);

    Widget toolButton(_DrawTool tool, IconData icon) => IconButton(
      icon: Icon(icon, color: fg),
      tooltip: '',
      style: IconButton.styleFrom(
        backgroundColor: _tool == tool ? selectedBg : null,
      ),
      onPressed: () => setState(() => _tool = tool),
    );

    final toolbar = Material(
      color: widget.background,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 2,
          runSpacing: 2,
          children: [
            toolButton(_DrawTool.pen, Icons.edit),
            toolButton(_DrawTool.eraser, Icons.auto_fix_normal),
            toolButton(_DrawTool.select, Icons.near_me_outlined),
            toolButton(_DrawTool.sticky, Icons.sticky_note_2_outlined),
            toolButton(_DrawTool.text, Icons.text_fields),
            const SizedBox(width: 6),
            GestureDetector(
              onTap: () => _tool == _DrawTool.sticky
                  ? _pickColor(
                      strings,
                      current: _stickyColor,
                      presets: _stickyColors,
                      onPicked: (c) => setState(() => _stickyColor = c),
                    )
                  : _pickColor(
                      strings,
                      current: _color,
                      presets: _presetColors,
                      onPicked: (c) => setState(() => _color = c),
                    ),
              child: Container(
                width: 28,
                height: 28,
                decoration: appBoxDecoration(
                  context,
                  color: Color(
                    _tool == _DrawTool.sticky ? _stickyColor : _color,
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(color: fg.withValues(alpha: 0.5)),
                ),
              ),
            ),
            SizedBox(
              width: 120,
              child: Slider(
                min: 1,
                max: 30,
                value: _width,
                onChanged: (v) => setState(() => _width = v),
              ),
            ),
            IconButton(
              icon: Icon(Icons.undo, color: fg),
              tooltip: '',
              onPressed: _myStrokeIds.isEmpty ? null : _undo,
            ),
            IconButton(
              icon: Icon(Icons.redo, color: fg),
              tooltip: '',
              onPressed: _redoStack.isEmpty ? null : _redo,
            ),
            IconButton(
              icon: Icon(Icons.backspace_outlined, color: fg),
              tooltip: '',
              onPressed: _selectedId == null ? null : _deleteSelected,
            ),
            IconButton(
              icon: Icon(Icons.delete_sweep_outlined, color: fg),
              tooltip: '',
              onPressed: _visibleStrokes.isEmpty && _visibleObjects.isEmpty
                  ? null
                  : () => _clearAll(strings, linesOnly: false),
            ),
            IconButton(
              icon: Icon(Icons.gesture, color: fg),
              tooltip: '',
              onPressed: _visibleStrokes.isEmpty
                  ? null
                  : () => _clearAll(strings, linesOnly: true),
            ),
            const SizedBox(width: 6),
            // ズーム（2026-10-10追加）。ピンチ・Ctrl＋ホイールでも操作出来る。
            IconButton(
              icon: Icon(Icons.zoom_out, color: fg),
              tooltip: '',
              onPressed: _zoom <= kDrawMinZoom + 0.0001
                  ? null
                  : () => _zoomByStep(1 / kDrawZoomStep),
            ),
            TextButton(
              // 倍率表示。タップで100%（画面幅フィット）へ戻す。
              onPressed: () {
                _stopZoomAnimation();
                _applyZoom(1.0, Offset.zero);
              },
              child: Text(
                '${(_zoom * 100).round()}%',
                style: TextStyle(color: fg),
              ),
            ),
            IconButton(
              icon: Icon(Icons.zoom_in, color: fg),
              tooltip: '',
              onPressed: _zoom >= kDrawMaxZoom - 0.0001
                  ? null
                  : () => _zoomByStep(kDrawZoomStep),
            ),
          ],
        ),
      ),
    );

    return Column(
      children: [
        toolbar,
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              _viewportSize = constraints.biggest;
              // 画面幅フィットの倍率に、ズーム倍率を掛けたものが実効倍率
              // （2026-10-10）。ポインタの座標変換・描画・キャンバスの大きさは
              // 全てこの実効倍率基準。
              final fitScale = constraints.maxWidth / NoteStroke.canvasWidth;
              final scale = fitScale * _zoom;
              final bounds = _contentBounds();
              final origin = bounds.topLeft;
              _syncScrollToOrigin(origin, scale);
              final visible = _visibleStrokes;
              final visibleObjects = _visibleObjects;
              final canvasWidth = bounds.width * scale;
              final contentWidth = math.max(constraints.maxWidth, canvasWidth);
              return Focus(
                focusNode: _focusNode,
                onKeyEvent: (node, event) {
                  if (event is! KeyDownEvent ||
                      _selectedId == null ||
                      _editingId != null) {
                    return KeyEventResult.ignored;
                  }
                  final key = event.logicalKey;
                  if (key == LogicalKeyboardKey.delete ||
                      key == LogicalKeyboardKey.backspace) {
                    _deleteSelected();
                    return KeyEventResult.handled;
                  }
                  return KeyEventResult.ignored;
                },
                child: Listener(
                  key: _viewportKey,
                  onPointerDown: _onViewportPointerDown,
                  onPointerMove: _onViewportPointerMove,
                  onPointerUp: _onViewportPointerEnd,
                  onPointerCancel: _onViewportPointerEnd,
                  onPointerSignal: _onViewportSignal,
                  onPointerPanZoomStart: _onPanZoomStart,
                  onPointerPanZoomUpdate: _onPanZoomUpdate,
                  child: ColoredBox(
                    color: widget.background,
                    // スクロールバーは太く・常に表示して掴みやすくする（2026-11-05）。標準の
                    // 自動のバー（細く、ホバーするまで見えにくい）は止め、ビューポートの縁に
                    // 縦・横を自前で置く。縦のバーは内側の縦スクロールを`depth == 1`で拾う。
                    child: ScrollConfiguration(
                      behavior: ScrollConfiguration.of(
                        context,
                      ).copyWith(scrollbars: false),
                      child: Scrollbar(
                        controller: _scrollController,
                        notificationPredicate: (n) => n.depth == 1,
                        thumbVisibility: true,
                        interactive: true,
                        thickness: 16,
                        radius: const Radius.circular(8),
                        child: Scrollbar(
                          controller: _hController,
                          thumbVisibility: true,
                          interactive: true,
                          thickness: 16,
                          radius: const Radius.circular(8),
                          child: SingleChildScrollView(
                            controller: _hController,
                            scrollDirection: Axis.horizontal,
                            physics: const NeverScrollableScrollPhysics(),
                            child: SizedBox(
                              width: contentWidth,
                              height: constraints.maxHeight,
                              child: SingleChildScrollView(
                                controller: _scrollController,
                                physics: const NeverScrollableScrollPhysics(),
                                // 縮小で幅が画面幅に満たない時は、キャンバスを中央に置く。
                                child: Center(
                                  child: Listener(
                                    onPointerDown: (e) =>
                                        _onPointerDown(e, scale, origin),
                                    onPointerMove: (e) =>
                                        _onPointerMove(e, scale, origin),
                                    onPointerUp: (e) =>
                                        _onPointerEnd(e, scale, origin),
                                    onPointerCancel: (e) =>
                                        _onPointerEnd(e, scale, origin),
                                    child: Container(
                                      width: canvasWidth,
                                      height: bounds.height * scale,
                                      color: Colors.white,
                                      child: Stack(
                                        children: [
                                          RepaintBoundary(
                                            child: CustomPaint(
                                              size: Size.infinite,
                                              painter: _ObjectsPainter(
                                                visibleObjects,
                                                _selectedId,
                                                _dragId,
                                                _dragDelta,
                                                _liveRect,
                                                _resizeId,
                                                _editingId,
                                                _editingHeight(),
                                                _fontFamily,
                                                () => _visibleLogical(
                                                  scale,
                                                  origin,
                                                ),
                                                _scrollRepaint,
                                                _tool == _DrawTool.text
                                                    ? Color(
                                                        _color,
                                                      ).withValues(alpha: 0.4)
                                                    : Color(_stickyColor),
                                                _tool == _DrawTool.sticky ||
                                                    _tool == _DrawTool.text,
                                                widget.foreground,
                                                scale,
                                                origin,
                                              ),
                                            ),
                                          ),
                                          RepaintBoundary(
                                            child: CustomPaint(
                                              size: Size.infinite,
                                              painter: _StrokesPainter(
                                                visible,
                                                scale,
                                                origin,
                                                () => _visibleLogical(
                                                  scale,
                                                  origin,
                                                ),
                                                _scrollRepaint,
                                              ),
                                            ),
                                          ),
                                          CustomPaint(
                                            size: Size.infinite,
                                            painter: _CurrentStrokePainter(
                                              _currentPoints,
                                              Color(_color),
                                              _width,
                                              scale,
                                              origin,
                                            ),
                                          ),
                                          if (_editingObject != null)
                                            _buildEditor(
                                              strings,
                                              scale,
                                              origin,
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _StrokesPainter extends CustomPainter {
  _StrokesPainter(
    this.strokes,
    this.scale,
    this.origin,
    this.visibleRect,
    Listenable scrollRepaint,
  ) : super(repaint: scrollRepaint);

  final Rect Function() visibleRect;

  final List<NoteStroke> strokes;
  final double scale;

  /// 領域の左上の論理座標（負にもなる）。
  final Offset origin;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(scale);
    canvas.translate(-origin.dx, -origin.dy);
    final visible = visibleRect();
    for (final s in strokes) {
      if (!s.bounds.overlaps(visible)) continue;
      paintNoteStroke(canvas, s);
    }
  }

  @override
  bool shouldRepaint(_StrokesPainter old) =>
      old.scale != scale ||
      old.origin != origin ||
      !identical(old.strokes, strokes);
}

class _CurrentStrokePainter extends CustomPainter {
  _CurrentStrokePainter(
    this.points,
    this.color,
    this.width,
    this.scale,
    this.origin,
  ) : super(repaint: points);

  final ValueNotifier<List<Offset>> points;
  final Color color;
  final double width;
  final double scale;
  final Offset origin;

  @override
  void paint(Canvas canvas, Size size) {
    final list = points.value;
    if (list.isEmpty) return;
    canvas.scale(scale);
    canvas.translate(-origin.dx, -origin.dy);
    paintNoteStroke(
      canvas,
      NoteStroke(
        strokeId: '',
        points: [
          for (final p in list) ...[p.dx, p.dy],
        ],
        color: color.toARGB32(),
        width: width,
        authorId: '',
      ),
    );
  }

  @override
  bool shouldRepaint(_CurrentStrokePainter old) =>
      old.color != color ||
      old.width != width ||
      old.scale != scale ||
      old.origin != origin;
}

class _ObjectsPainter extends CustomPainter {
  _ObjectsPainter(
    this.objects,
    this.selectedId,
    this.dragId,
    this.dragDelta,
    this.liveRect,
    this.resizeId,
    this.editingId,
    this.editingHeight,
    this.fontFamily,
    this.visibleRect,
    Listenable scrollRepaint,
    this.createColor,
    this.creating,
    this.selectionColor,
    this.scale,
    this.origin,
  ) : super(repaint: Listenable.merge([dragDelta, liveRect, scrollRepaint]));

  final List<NoteObject> objects;
  final String? selectedId;
  final String? dragId;
  final ValueNotifier<Offset> dragDelta;
  final ValueNotifier<Rect?> liveRect;
  final String? resizeId;
  final String? editingId;

  /// 入力中の付箋の高さ（文字に合わせて伸びた分を含む）。
  final double? editingHeight;
  final String? fontFamily;
  final Rect Function() visibleRect;
  final Color createColor;
  final bool creating;
  final Color selectionColor;
  final double scale;
  final Offset origin;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(scale);
    canvas.translate(-origin.dx, -origin.dy);
    final live = liveRect.value;
    final visible = visibleRect();
    final handlePaint = Paint()..color = const Color(0xFFFFFFFF);
    final handleBorder = Paint()
      ..color = selectionColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 / scale;
    for (final o in objects) {
      var shown = o;
      if (o.objectId == dragId) {
        shown = o.copyWith(
          x: o.x + dragDelta.value.dx,
          y: o.y + dragDelta.value.dy,
        );
      } else if (o.objectId == resizeId && live != null) {
        shown = o.copyWith(
          x: live.left,
          y: live.top,
          w: live.width,
          h: live.height,
        );
      }
      if (!shown.rect.inflate(4).overlaps(visible) && o.objectId != editingId) {
        continue;
      }
      // 入力中は、文字を入力欄が描く（二重に出さない）。
      paintNoteObject(
        canvas,
        o.objectId == editingId
            ? shown.copyWith(text: '', h: editingHeight)
            : shown,
        fontFamily: fontFamily,
      );
      if (o.objectId == selectedId) {
        final r = shown.rect;
        canvas.drawRect(
          r.inflate(3 / scale),
          Paint()
            ..color = selectionColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2 / scale,
        );
        final half = 6 / scale;
        for (final c in [r.topLeft, r.topRight, r.bottomLeft, r.bottomRight]) {
          final hr = Rect.fromCenter(
            center: c,
            width: half * 2,
            height: half * 2,
          );
          canvas.drawRect(hr, handlePaint);
          canvas.drawRect(hr, handleBorder);
        }
      }
    }
    // 付箋ツールで枠をドラッグしている間のプレビュー。
    if (creating && resizeId == null && live != null) {
      final rrect = RRect.fromRectAndRadius(live, const Radius.circular(8));
      canvas.drawRRect(
        rrect,
        Paint()..color = createColor.withValues(alpha: 0.6),
      );
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = selectionColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5 / scale,
      );
    }
  }

  @override
  bool shouldRepaint(_ObjectsPainter old) =>
      old.scale != scale ||
      old.origin != origin ||
      old.selectedId != selectedId ||
      old.dragId != dragId ||
      old.resizeId != resizeId ||
      old.editingId != editingId ||
      old.editingHeight != editingHeight ||
      old.fontFamily != fontFamily ||
      old.createColor != createColor ||
      old.creating != creating ||
      !identical(old.objects, objects);
}
