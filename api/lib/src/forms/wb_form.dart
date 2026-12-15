import 'dart:async';

import 'package:flutter/widgets.dart';

import '../interaction/kit_ui.dart';
import '../theme/wb_theme.dart';

/// Keep one stable field instance for the lifetime of the controller. A
/// validator can read sibling fields in the same immutable snapshot.
@immutable
class WbField<T> {
  const WbField({required this.id, required this.initialValue, this.validate});
  final String id;
  final T initialValue;
  final FutureOr<String?> Function(T value, WbValues values)? validate;
  FutureOr<String?> _check(WbValues values) =>
      validate?.call(values.read(this), values);
  bool _accepts(Object? value) => value is T;
}

/// Immutable submitted or pending values keyed by typed field descriptors.
class WbValues {
  WbValues._(Map<WbField<Object?>, Object?> values)
    : _values = Map.unmodifiable(values);
  final Map<WbField<Object?>, Object?> _values;
  T read<T>(WbField<T> field) {
    if (!_values.containsKey(field)) {
      throw ArgumentError('Unknown field ${field.id}');
    }
    return _values[field] as T;
  }

  Map<String, Object?> toMap() =>
      Map.unmodifiable({for (final e in _values.entries) e.key.id: e.value});
}

/// Owns field values, validation generations and a last-successful baseline.
/// Dispose this controller in the host. All validators run on each change
/// because they may depend on any other field.
class WbFormController extends ChangeNotifier {
  WbFormController(
    Iterable<WbField<Object?>> fields, {
    this.debounce = const Duration(milliseconds: 180),
    this.validationFailure = 'Validation failed',
  }) {
    final ids = <String>{};
    for (final field in fields) {
      if (!ids.add(field.id)) {
        throw ArgumentError('Duplicate field ID: ${field.id}');
      }
      _data[field] = field.initialValue;
    }
    _baseline = values;
  }

  final Duration debounce;
  final String validationFailure;
  final _data = <WbField<Object?>, Object?>{};
  late WbValues _baseline;
  Map<WbField<Object?>, String> _errors = {};
  int _revision = 0;
  bool _validating = false, _submitting = false, _disposed = false;
  Timer? _timer;
  Object? _failure;
  WbValues get values => WbValues._(_data);
  T read<T>(WbField<T> field) {
    if (!_data.containsKey(field)) {
      throw ArgumentError('Unknown field ${field.id}');
    }
    return _data[field] as T;
  }

  bool get validating => _validating;
  bool get submitting => _submitting;
  Object? get failure => _failure;
  bool get dirty => _data.keys.any(isDirty);
  bool isDirty(WbField<Object?> field) => read(field) != _baseline.read(field);
  String? error(WbField<Object?> field) => _errors[field];
  bool get hasErrors => _errors.isNotEmpty;

  /// Current changes relative to the last successful save or loaded record.
  Map<String, Object?> get changes => Map.unmodifiable({
    for (final entry in _data.entries)
      if (isDirty(entry.key)) entry.key.id: entry.value,
  });

  /// Loads a complete record and invalidates older validation results.
  /// Rejects unknown, missing or mistyped fields before changing any value.
  /// Returns false during a save or after disposal.
  bool replaceBaseline(Map<String, Object?> record) {
    if (_disposed || _submitting) return false;
    final next = <WbField<Object?>, Object?>{};
    for (final field in _data.keys) {
      if (!record.containsKey(field.id) || !field._accepts(record[field.id])) {
        throw ArgumentError('Missing or invalid value for ${field.id}');
      }
      next[field] = record[field.id];
    }
    if (next.length != record.length) throw ArgumentError('Unknown field');
    _baseline = WbValues._(next);
    reset();
    return true;
  }

  void set<T>(WbField<T> field, T value) {
    if (_disposed || _submitting) return;
    if (!field._accepts(value)) {
      throw ArgumentError('Invalid value for ${field.id}');
    }
    if (read(field) == value) return;
    _data[field] = value;
    _changed();
  }

  void reset([WbField<Object?>? field]) {
    if (_disposed || _submitting) return;
    if (field != null) {
      _data[field] = _baseline.read(field);
      _changed();
    } else {
      _data.addAll(_baseline._values);
      _timer?.cancel();
      _revision++;
      _failure = null;
      _validating = false;
      _errors = {};
      notifyListeners();
    }
  }

  void _changed() {
    _timer?.cancel();
    _revision++;
    _failure = null;
    _errors = {};
    _validating = true;
    _timer = Timer(debounce, validate);
    notifyListeners();
  }

  Future<bool> validate() async {
    if (_disposed || _submitting) return false;
    return _validate(values);
  }

  Future<bool> _validate(WbValues snapshot) async {
    _timer?.cancel();
    final revision = ++_revision;
    _validating = true;
    notifyListeners();
    final errors = <WbField<Object?>, String>{};
    await Future.wait(
      _data.keys.map((field) async {
        try {
          final message = await field._check(snapshot);
          if (message != null) errors[field] = message;
        } catch (_) {
          errors[field] = validationFailure;
        }
      }),
    );
    if (_disposed || revision != _revision) return false;
    _errors = errors;
    _validating = false;
    notifyListeners();
    return errors.isEmpty && revision == _revision;
  }

  /// Validates once, suppresses duplicates, and advances the baseline only if
  /// the host succeeds. A thrown persistence error is available in [failure].
  Future<bool> submit(FutureOr<void> Function(WbValues values) save) async {
    if (_disposed || _submitting) return false;
    final snapshot = values;
    _submitting = true;
    _failure = null;
    try {
      if (!await _validate(snapshot) || _disposed) return false;
      await save(snapshot);
      if (_disposed) return false;
      _baseline = snapshot;
      return true;
    } catch (e) {
      if (!_disposed) _failure = e;
      return false;
    } finally {
      _submitting = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _revision++;
    super.dispose();
  }
}

/// Rebuilds a form from a host-owned controller without a global model.
class WbForm extends StatelessWidget {
  const WbForm({super.key, required this.controller, required this.builder});
  final WbFormController controller;
  final Widget Function(BuildContext context, WbFormController form) builder;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => builder(context, controller),
  );
}

/// A single-line field for a string descriptor. Other types can use arbitrary
/// widgets bound via WbFormController.read and set.
class WbFormTextField extends StatelessWidget {
  const WbFormTextField({
    super.key,
    required this.controller,
    required this.field,
    required this.label,
    this.hint,
    this.showLabel = true,
    this.enabled = true,
    this.onSubmitted,
    this.showError = true,
  });
  final WbFormController controller;
  final WbField<String> field;
  final String label;
  final String? hint;
  final bool showLabel, enabled, showError;
  final VoidCallback? onSubmitted;
  @override
  Widget build(BuildContext context) => WbForm(
    controller: controller,
    builder: (context, form) {
      final t = WbTheme.of(context);
      final error = form.error(field);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showLabel)
            ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  label,
                  style: t.caption.copyWith(color: t.colors.muted),
                ),
              ),
            ),
          KitInput(
            key: ValueKey((controller, field)),
            label: label,
            hint: hint,
            value: form.read(field),
            enabled: enabled && !form.submitting,
            onChanged: (s) => form.set(field, s),
            onSubmitted: onSubmitted,
          ),
          if (showError && error != null)
            Semantics(
              liveRegion: true,
              child: Text(
                error,
                style: t.caption.copyWith(color: t.colors.error),
              ),
            ),
        ],
      );
    },
  );
}
