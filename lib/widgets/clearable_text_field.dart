import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderEditable;
import 'package:flutter/services.dart';
import 'app_text_context_menu.dart';

/// 中身を一括で消す×ボタン付きのテキストボックス（2026-12-01）。[TextField]と同じ名前の引数を
/// そのまま渡す。次の時だけ、右端に×を出す: 1行・編集できる・パスワードではない・フォーカスが有る・
/// 文字が有る。複数行・読み取り専用・パスワード系・空・フォーカスなしの時は、通常の[TextField]と同じ。
/// 既に`suffixIcon`が有る入力欄は、×をその手前に並べ、既存のアイコンを残す。
///
/// 押すと、中身を消して`onChanged('')`を呼び（プログラムからの消去では呼ばれない為）、
/// フォーカスは残して続けて入力できる。
class ClearableTextField extends StatefulWidget {
  const ClearableTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.decoration = const InputDecoration(),
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.style,
    this.textAlign = TextAlign.start,
    this.textAlignVertical,
    this.textDirection,
    this.autofocus = false,
    this.readOnly = false,
    this.showCursor,
    this.obscureText = false,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.maxLines = 1,
    this.minLines,
    this.expands = false,
    this.maxLength,
    this.maxLengthEnforcement,
    this.onChanged,
    this.onEditingComplete,
    this.onSubmitted,
    this.onTap,
    this.onTapOutside,
    this.inputFormatters,
    this.enabled,
    this.cursorColor,
    this.cursorWidth = 2.0,
    this.scrollPadding = const EdgeInsets.all(20),
    this.autofillHints,
    this.buildCounter,
    this.contextMenuBuilder = appTextContextMenu,
    this.mouseCursor,
    this.selectionControls,
    this.scrollController,
    this.spellCheckConfiguration,
    this.restorationId,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final InputDecoration decoration;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final TextStyle? style;
  final TextAlign textAlign;
  final TextAlignVertical? textAlignVertical;
  final TextDirection? textDirection;
  final bool autofocus;
  final bool readOnly;
  final bool? showCursor;
  final bool obscureText;
  final bool autocorrect;
  final bool enableSuggestions;
  final int? maxLines;
  final int? minLines;
  final bool expands;
  final int? maxLength;
  final MaxLengthEnforcement? maxLengthEnforcement;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onEditingComplete;
  final ValueChanged<String>? onSubmitted;
  final GestureTapCallback? onTap;
  final TapRegionCallback? onTapOutside;
  final List<TextInputFormatter>? inputFormatters;
  final bool? enabled;
  final Color? cursorColor;
  final double cursorWidth;
  final EdgeInsets scrollPadding;
  final Iterable<String>? autofillHints;
  final InputCounterWidgetBuilder? buildCounter;
  final EditableTextContextMenuBuilder? contextMenuBuilder;

  final MouseCursor? mouseCursor;
  final TextSelectionControls? selectionControls;
  final ScrollController? scrollController;
  final SpellCheckConfiguration? spellCheckConfiguration;
  final String? restorationId;

  /// ×を出せる種類の入力欄か（1行・編集できる・パスワードではない）。
  bool get _clearable =>
      enabled != false &&
      !readOnly &&
      !obscureText &&
      !expands &&
      maxLines == 1 &&
      (minLines == null || minLines! <= 1);

  @override
  State<ClearableTextField> createState() => _ClearableTextFieldState();
}

class _ClearableTextFieldState extends State<ClearableTextField> {
  TextEditingController? _ownController;
  FocusNode? _ownFocusNode;

  static const _buttonSize = 28.0;
  static const _iconSize = 18.0;
  final _fieldKey = GlobalKey();
  final _buttonKey = GlobalKey();

  /// ×の右に足す余白。入力欄の左の余白（テーマ・枠の種類で変わる）と同じになるよう、実際の配置を
  /// 測って決める（2026-12-01）。左右が不均等だと、×が右に寄って見える。
  double _trailing = 0;

  TextEditingController get _controller =>
      widget.controller ?? (_ownController ??= TextEditingController());
  FocusNode get _focusNode =>
      widget.focusNode ?? (_ownFocusNode ??= FocusNode());

  @override
  void dispose() {
    _ownController?.dispose();
    _ownFocusNode?.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
    _focusNode.requestFocus();
  }

  InputDecoration _decorate(BuildContext context, bool showClear) {
    final base = widget.decoration;
    if (!showClear) return base;
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    final clearButton = SizedBox(
      key: _buttonKey,
      width: _buttonSize,
      height: _buttonSize,
      child: IconButton(
        tooltip: '',
        padding: EdgeInsets.zero,
        iconSize: _iconSize,
        color: color,
        icon: const Icon(Icons.close),
        onPressed: _clear,
      ),
    );
    final existing = base.suffixIcon;
    if (existing != null) {
      // 既存のアイコンが有る時は、元の余白・大きさのまま、×を手前に足す。
      return base.copyWith(
        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [clearButton, existing],
        ),
      );
    }
    return base.copyWith(
      suffixIcon: Padding(
        padding: EdgeInsets.only(right: _trailing),
        child: clearButton,
      ),
      suffixIconConstraints:
          base.suffixIconConstraints ??
          const BoxConstraints(minWidth: 0, minHeight: _buttonSize),
    );
  }

  RenderEditable? _findEditable(RenderObject root) {
    RenderEditable? found;
    void visit(RenderObject node) {
      if (found != null) return;
      if (node is RenderEditable) {
        found = node;
        return;
      }
      node.visitChildren(visit);
    }

    visit(root);
    return found;
  }

  /// ×の右の余白を、文字の左の余白に揃える。1度合わせれば、以後の出入りでも保つ。
  void _balance() {
    if (!mounted || widget.decoration.suffixIcon != null) return;
    final field = _fieldKey.currentContext?.findRenderObject();
    final button = _buttonKey.currentContext?.findRenderObject();
    if (field is! RenderBox || button is! RenderBox) return;
    final editable = _findEditable(field);
    if (editable == null || !field.attached || !button.attached) return;
    final fieldLeft = field.localToGlobal(Offset.zero).dx;
    final leftGap = editable.localToGlobal(Offset.zero).dx - fieldLeft;
    final iconRight =
        button.localToGlobal(Offset.zero).dx + (_buttonSize + _iconSize) / 2;
    final rightGap = fieldLeft + field.size.width - iconRight;
    final diff = leftGap - rightGap;
    if (diff.abs() > 0.5) {
      setState(() => _trailing = (_trailing + diff).clamp(0.0, 64.0));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_controller, _focusNode]),
      builder: (context, _) {
        final showClear =
            widget._clearable &&
            _focusNode.hasFocus &&
            _controller.text.isNotEmpty;
        if (showClear) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _balance());
        }
        return TextField(
          key: _fieldKey,
          controller: _controller,
          focusNode: _focusNode,
          decoration: _decorate(context, showClear),
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          textCapitalization: widget.textCapitalization,
          style: widget.style,
          textAlign: widget.textAlign,
          textAlignVertical: widget.textAlignVertical,
          textDirection: widget.textDirection,
          autofocus: widget.autofocus,
          readOnly: widget.readOnly,
          showCursor: widget.showCursor,
          obscureText: widget.obscureText,
          autocorrect: widget.autocorrect,
          enableSuggestions: widget.enableSuggestions,
          maxLines: widget.maxLines,
          minLines: widget.minLines,
          expands: widget.expands,
          maxLength: widget.maxLength,
          maxLengthEnforcement: widget.maxLengthEnforcement,
          onChanged: widget.onChanged,
          onEditingComplete: widget.onEditingComplete,
          onSubmitted: widget.onSubmitted,
          onTap: widget.onTap,
          onTapOutside: widget.onTapOutside,
          inputFormatters: widget.inputFormatters,
          enabled: widget.enabled,
          cursorColor: widget.cursorColor,
          cursorWidth: widget.cursorWidth,
          scrollPadding: widget.scrollPadding,
          autofillHints: widget.autofillHints,
          buildCounter: widget.buildCounter,
          contextMenuBuilder: widget.contextMenuBuilder,
          mouseCursor: widget.mouseCursor,
          selectionControls: widget.selectionControls,
          scrollController: widget.scrollController,
          spellCheckConfiguration: widget.spellCheckConfiguration,
          restorationId: widget.restorationId,
        );
      },
    );
  }
}
