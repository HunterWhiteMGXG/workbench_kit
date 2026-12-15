import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/semantics.dart';

// In the Windows embedder changing a label in place can be silent, while
// sending an explicit alert can cause Narrator to read it twice. Refresh
// just the focused semantics boundary and retain its actual Flutter child.
bool get nativeWindows =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

bool get windowsAccessibility =>
    nativeWindows && SemanticsBinding.instance.semanticsEnabled;
