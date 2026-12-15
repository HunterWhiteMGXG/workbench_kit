/// A node also serves as the lifetime token for its child request. Removal
/// followed by reinsertion creates a different node even when IDs match.
class TreeEntry<T extends Object, K extends Object> {
  TreeEntry(this.item, this.id, this.folder, [this.parent])
    : depth = parent == null ? 0 : parent.depth + 1;

  T item;
  final K id;
  final bool folder;
  final TreeEntry<T, K>? parent;
  final int depth;
  List<TreeEntry<T, K>>? children;
  bool loading = false;
  bool failed = false;
  int row = 0;
}

/// [visible] contains keyboard targets, [rows] includes inline status rows.
/// Both are rebuilt on structural changes, never by scrolling or key movement.
class TreeIndex<T extends Object, K extends Object> {
  List<TreeEntry<T, K>> _roots = [];
  Map<K, TreeEntry<T, K>> _byId = {};
  final visible = <TreeEntry<T, K>>[];
  final positions = <K, int>{};
  final rows = <({TreeEntry<T, K> entry, bool status})>[];

  bool contains(TreeEntry<T, K> entry) => identical(_byId[entry.id], entry);

  TreeEntry<T, K>? nearest(K? id) {
    var node = _byId[id];
    while (node != null && !positions.containsKey(node.id)) {
      node = node.parent;
    }
    return node;
  }

  void setRoots(List<T> roots, K Function(T) idOf, bool Function(T) folder) {
    final next = <K, TreeEntry<T, K>>{};
    final ordered = <TreeEntry<T, K>>[];
    for (final item in roots) {
      final id = idOf(item);
      final branch = folder(item);
      final old = _byId[id];
      if (next.containsKey(id)) throw StateError('Duplicate root ID: $id');
      final entry = old != null && old.parent == null && old.folder == branch
          ? old
          : TreeEntry<T, K>(item, id, branch);
      entry.item = item;
      next[id] = entry;
      ordered.add(entry);
    }

    // Keep only the subtrees of retained roots, including collapsed branches.
    final stack = [...ordered];
    while (stack.isNotEmpty) {
      final children = stack.removeLast().children;
      if (children == null) continue;
      for (final child in children) {
        if (next.containsKey(child.id)) {
          throw StateError('Root conflicts with descendant ID: ${child.id}');
        }
        next[child.id] = child;
        stack.add(child);
      }
    }
    _byId = next;
    _roots = ordered;
  }

  void attach(
    TreeEntry<T, K> parent,
    List<T> items,
    K Function(T) idOf,
    bool Function(T) folder,
  ) {
    // Validate the complete response before publishing any child IDs. This
    // also rejects references to ancestors and to hidden siblings' children.
    final batch = <K, TreeEntry<T, K>>{};
    for (final item in items) {
      final id = idOf(item);
      if (_byId.containsKey(id) || batch.containsKey(id)) {
        throw StateError('Duplicate or cyclic ID $id under ${parent.id}');
      }
      batch[id] = TreeEntry<T, K>(item, id, folder(item), parent);
    }
    _byId.addAll(batch);
    parent.children = batch.values.toList(growable: false);
  }

  void flatten(Set<K> expanded, void Function(TreeEntry<T, K>) request) {
    visible.clear();
    positions.clear();
    rows.clear();
    final stack = _roots.reversed.toList();
    while (stack.isNotEmpty) {
      final node = stack.removeLast();
      positions[node.id] = visible.length;
      visible.add(node);
      node.row = rows.length;
      rows.add((entry: node, status: false));
      if (!node.folder || !expanded.contains(node.id)) continue;
      if (node.children == null && !node.failed && !node.loading) {
        request(node);
      }
      final children = node.children;
      if (children == null || children.isEmpty) {
        rows.add((entry: node, status: true));
      } else {
        stack.addAll(children.reversed);
      }
    }
  }
}
