import 'package:flutter/services.dart';

/// Web以外では、前もって準備するものは無い。
void ensureImeTracking() {}

bool isImeComposing(TextEditingValue value) =>
    value.composing.isValid && !value.composing.isCollapsed;
