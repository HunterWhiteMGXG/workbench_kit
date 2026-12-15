# Workbench Kit quick start

Workbench Kit provides ten keyboard-friendly widgets for Flutter productivity apps. The core depends only on the Flutter SDK. The example uses Material. The 0.2.0-rc.4 candidate was tested with Flutter 3.44.9 and 3.50.3 on Windows x64. Both web builds were tested in Chrome and Edge. The package is [MIT licensed](../LICENSE).

[Browse components](https://hunterwhitemgxg.github.io/workbench_kit/) · [Try the workspace](https://hunterwhitemgxg.github.io/workbench_kit/?page=workspace) · [Open Studio](https://hunterwhitemgxg.github.io/workbench_kit/?page=studio) · [API reference](https://hunterwhitemgxg.github.io/workbench_kit/api/) · [Download RC4](https://github.com/HunterWhiteMGXG/workbench_kit/releases/tag/v0.2.0-rc.4)

## Run the example

```sh
flutter pub get
cd example
flutter run -d windows
```

Use `flutter run -d chrome` for the web demo. Use the language switch in the header. In **Examples**, open **Workspace** to assign an owner, or **Studio** to rename sample files, dock tabs, edit metadata and paste dimensions. Both use in-memory data. The page query parameters are `?page=workspace`, `?page=tree` and `?page=studio`.

## Add to an app

Pin the release candidate with a Git dependency, or use a path dependency pointing at a local checkout.

```yaml
dependencies:
  workbench_kit:
    git:
      url: https://github.com/HunterWhiteMGXG/workbench_kit.git
      ref: v0.2.0-rc.4
```

Run `flutter pub get` in the app. Import `package:workbench_kit/workbench_kit.dart`. A MaterialApp or WidgetsApp with a Navigator provides the normal host environment. No global initialization is required.

```dart
import 'package:flutter/widgets.dart';
import 'package:workbench_kit/workbench_kit.dart';

class Owner extends StatefulWidget {
  const Owner({super.key});
  @override
  State<Owner> createState() => _OwnerState();
}

class _OwnerState extends State<Owner> {
  int? id;
  static const names = {1: 'Lee · Design', 2: 'Lee · Product'};

  @override
  Widget build(BuildContext context) => WbSelect<int, int>(
    label: 'Owner',
    value: id,
    idOf: (id) => id,
    labelOf: (id) => names[id]!,
    loadOptions: (q) => names.keys.where((id) =>
        names[id]!.toLowerCase().contains(q.toLowerCase())).toList(),
    onChanged: (value) => setState(() => id = value),
    allowClear: true,
  );
}
```

## Choose the components

- **WbSelect** accepts synchronous or asynchronous search results. Keep the selected value in the host and give each resource its own key. A WbSelectController can open a mounted field from a command.
- **WbTree** needs a bounded height, stable unique IDs, a directory predicate and a child loader. Pass the latest selected ID and expanded set back after each callback. Change the key to invalidate cached children when switching data sources.
- **WbCommandScope**, **WbContextMenu** and **WbCommandPalette** share command IDs. The closest scope wins. The menu key or Shift+F10 opens a focused target's menu. Ctrl+K opens search inside the scope. Escape goes back one level. Text fields keep their typing shortcuts.
- **WbFileExplorer** adds F2 rename and confirmed deletion to a tree. Resolve the current object by ID. Update the model on success and throw on failure. The application provides storage and permissions.
- **WbSplitView** takes a ratio, minimum sizes and an optional collapsed side. Drag the divider, press arrows to resize or double-click to collapse. **WbDockLayout** supports drag previews and two tab groups in one window. Save `layout.toJson()` in the host and restore it with `WbDockState.restore(json, panelIds)`.
- **WbForm** and **WbPropertyGrid** can share one WbFormController per draft. Keep WbField instances stable, read dependent fields from a validation snapshot, and dispose the controller. The baseline changes only after a successful submission.
- **WbDataGrid** reads through a WbGridAdapter. Use Shift+arrows to extend a selection, Ctrl/Cmd+C and Ctrl/Cmd+V to transfer plain TSV, F2 or Enter to edit, and Escape to discard uncommitted changes. Validate the whole batch before committing. The adapter is responsible for atomic persistence. Use a different widget key when rows are reordered.

## Changes in 0.2.0-rc.4

Open the [component catalog](https://hunterwhitemgxg.github.io/workbench_kit/), press Ctrl+K to search by class name, and switch between the playground and the API tab. Each snippet uses data and callbacks supplied by your app. WbDataGrid supports mouse range selection, row numbers, an initial selection, custom cell content and configurable heights. All new parameters are optional.

## Changes in 0.2.0-rc.3

On Windows the focused search field describes the current option and its one-based position. Give duplicate names distinct labels, such as a name and team. WbStrings adds optional `optionPosition`, `skippedUnavailable`, `expanded` and `collapsed` overrides. WbTreeNodeState.isEmpty identifies a directory that has successfully loaded zero children. Existing constructors remain compatible.

## Changes in 0.2.0-rc.2

Grid editors advance with Tab and reverse with Shift+Tab after successful saves. Copying a single empty cell writes a quoted empty field. An empty system clipboard leaves the grid unchanged. Forms report only committed IME input. Dialogs are removed with their owning project. See the [release report](release.md) for native keyboard, accessibility and browser checks.

## Changes in 0.2.0-rc.1

Use Page Up and Page Down in a selector, tree, command list or grid. A selector controller supports `isOpen` and `close()`. Horizontal split panes respect RTL. The file explorer can reject invalid names with `validateName`. Forms expose `changes` and `replaceBaseline(record)`. Property grids support `query` and `changedOnly`. Quoted TSV preserves tabs, quotes and newlines. Esc cancels a correction before discarding the pending batch.

## Upgrade and verify

Existing 0.1.0-dev.2 calls remain valid. The new controllers and tree callbacks are optional. The new controls are experimental. The demo stores its layout in the current session. The grid builds rows on demand and lays out all columns in each row. It does not implement spreadsheet formulas or quoted CSV.

Run `flutter analyze`, `flutter test` and `dart tool/check_examples.dart` at the package root. From the example directory run `flutter test` and `flutter test integration_test -d windows`. See the [test report](acceptance.md), [workspace source](../example/lib/workspace.dart) and [studio source](../example/lib/studio.dart).
