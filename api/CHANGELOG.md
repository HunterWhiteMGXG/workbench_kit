# Changelog

## 0.2.0-rc.4

- Add a bilingual component catalog with interactive examples, API notes, search, configurable Dart snippets and responsive layouts. Keep the original integration scenarios accessible from the toolbar.
- Support mouse range selection, optional row numbers, initial selection, custom cell content and adjustable row and header heights in WbDataGrid. Add WbGridSelection.cellCount.

## 0.2.0-rc.3

- Give Windows Narrator a single focused source for option positions, selection, unavailable choices and retry results. Preserve the editing session across keyboard moves and Chinese composition.
- Expose folder expansion, loading, errors, empty directories and selected leaves on the Windows tree. Preserve custom row content when state changes.
- Add optional WbStrings overrides for spoken positions, skipped options and expansion. WbTreeNodeState.isEmpty reports loaded empty directories.
- Preserve Web accessibility focus and typed queries when resizing flips a selector above or below its trigger. Cover all four corners, pixel ratio changes and both popup directions.
- Keep leftover debug kernels and snapshots out of Windows Profile and Release example bundles after integration tests.
- Add ten regression cases. Check the active browser input before each simulated composition and verify the expanded branch and disabled option in the accessibility tree.

## 0.2.0-rc.2

- Keep form validation, commands, file names and grid drafts independent of in-progress IME composition. Replacing a form controller discards its unfinished editor.
- Keep the select trigger as the single named focus target. Update a persistent live region and announce keyboard navigation on Windows. Expose synchronous failures in the focused field name.
- Update open command lists when their scopes change. Preserve the highlighted command by ID. Remove abandoned menus and file dialogs without popping unrelated routes.
- Ignore clipboard responses after grid focus leaves. Preserve a single empty cell in TSV. Apply Tab, Shift+Tab and pointer destinations after a successful edit.
- Keep a preferred split ratio at visual limits and identify the active panel in the dock move action. New localized strings can be overridden through WbStrings.copyWith.
- Add 13 regression tests, native Microsoft Pinyin checks and a headed Chrome display timing check. Keep candidate files separate from local build and recording artifacts.

## 0.2.0-rc.1

- Add Page Up and Page Down to selectors, trees, command lists and grids. WbSelectController can dismiss a pending search and report its open state.
- Preserve submenu positions and check current file permissions before applying a rename or deletion. WbFileExplorer now accepts validateName.
- Support RTL split panes and recover layouts that would hide the last remaining panel.
- Add atomic record replacement and change sets to WbFormController. WbPropertyGrid can filter by text or edits and surface errors in collapsed groups.
- Preserve tabs, quotes and line breaks on grid clipboard round trips. Escape can cancel a correction without losing the previous batch.
- Move the gallery and tests to material_ui. The core widget package still depends only on the Flutter SDK.
- Add the MIT license, two-SDK checks, a browser test and a dry-run preparation tool. Existing dev.1 widget constructors remain compatible.

## 0.2.0-dev.1

- Add scoped commands, keyboard and pointer context menus, and a searchable command palette.
- Add a resizable split view, versioned two-group docking, and file actions with confirmation and retry.
- Add typed forms with asynchronous validation, grouped property editing, and an adapter-backed text grid with range selection and TSV transfer.
- Support command-driven opening through WbSelectController and row context actions in WbTree. Existing calls remain valid.
- Detach WbSelect overlay builders on disposal so old semantics nodes no longer retain the selector's input state.
- Focus inline grid editors immediately and restore input focus after a failed rename for keyboard-only retries.
- Add a panel studio, lifecycle and latency checks, and an independent documentation smoke test.

## 0.1.0-dev.2

- Add WbTree with controlled expansion, leaf selection, keyboard navigation, lazy loading and branch-level retry.
- Add localized tree states and customizable WbTreeNodeState row content.
- Add a 10,000-node demo, scroll benchmark and a resource workspace with per-file assignment, rollback and retry.

## 0.1.0-dev.1

- Add the controlled, searchable WbSelect single-select control.
- Add light and dark themes, compact and comfortable densities, and localized strings.
- Add a Windows and web component playground.
