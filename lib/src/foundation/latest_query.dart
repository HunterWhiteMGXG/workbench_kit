import 'dart:async';

/// Invalidating happens on edit, before the next debounce starts. Older work
/// can still finish, but can no longer publish data or errors.
class LatestQuery<T> {
  int _revision = 0;
  Timer? _timer;

  void invalidate() {
    _revision++;
    _timer?.cancel();
    _timer = null;
  }

  void run({
    required Duration delay,
    required FutureOr<T> Function() load,
    required void Function(T) onData,
    required void Function(Object error, StackTrace stack) onError,
  }) {
    invalidate();
    final revision = _revision;
    Future<void> execute() async {
      if (revision != _revision) return;
      final T value;
      try {
        value = await load();
      } catch (error, stack) {
        if (revision == _revision) onError(error, stack);
        return;
      }
      if (revision == _revision) onData(value);
    }

    if (delay == Duration.zero) {
      unawaited(execute());
    } else {
      _timer = Timer(delay, execute);
    }
  }
}
