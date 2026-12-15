import 'dart:js_interop';

@JS('window')
external _Window get _window;

extension type _Window(JSObject _) implements JSObject {
  external void addEventListener(
    String name,
    JSFunction listener,
    bool capture,
  );
  external void removeEventListener(
    String name,
    JSFunction listener,
    bool capture,
  );
}

/// Flutter 3.44's web semantics text field can omit the composing range.
/// Track only start/end while the search field has focus. Neither event's
/// content is inspected, modified, or forwarded.
void Function() watchComposition(void Function(bool) onChange) {
  final start = ((JSObject _) => onChange(true)).toJS;
  final end = ((JSObject _) => onChange(false)).toJS;
  _window.addEventListener('compositionstart', start, true);
  _window.addEventListener('compositionend', end, true);
  return () {
    _window.removeEventListener('compositionstart', start, true);
    _window.removeEventListener('compositionend', end, true);
  };
}
