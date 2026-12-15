import 'package:flutter/widgets.dart';

import 'gallery.dart';
import 'members.dart';

enum DemoMode {
  normal('正常', 'Normal'),
  search('搜索乱序', 'Slow search'),
  folder('加载失败', 'Load error'),
  save('保存失败', 'Save error'),
  large('万级树', '10k rows');

  const DemoMode(this.zh, this.en);
  final String zh, en;
  String label(BuildContext context) => context.t(zh, en);
}

class Resource {
  const Resource(this.id, this.zh, this.en, [this.children]);

  final String id, zh, en;
  final List<Resource>? children;
  bool get folder => children != null;
  String name(BuildContext context) => context.t(zh, en);
}

const _design = Resource('d-art', '设计稿', 'Design', [
  Resource('f-cover', '首页封面', 'Home cover'),
  Resource('f-splash', '启动图', 'Splash screen'),
  Resource('d-icons', '图标', 'Icons', [
    Resource('f-logo', '应用图标', 'App icon'),
    Resource('f-toolbar', '工具栏图标', 'Toolbar icons'),
  ]),
]);
const _regular = [
  _design,
  Resource('d-copy', '文案', 'Copy', [
    Resource('f-intro', '产品介绍', 'Overview'),
    Resource('f-changes', '更新日志', 'Release notes'),
  ]),
  Resource('d-archive', '历史归档', 'Archive', [
    Resource('f-old', '首页封面', 'Home cover'),
    Resource('d-empty', '草稿', 'Drafts', []),
  ]),
];

/// In-memory fixtures. Each session owns its data and failure injection.
class DemoProject {
  DemoProject(this.mode, this.autumn) {
    roots = mode == DemoMode.large
        ? List.generate(
            100,
            (i) => Resource(
              'd-$i',
              '目录 ${i + 1}',
              'Folder ${i + 1}',
              List.generate(
                99,
                (j) => Resource(
                  'f-$i-$j',
                  '文件 ${i + 1}–${j + 1}',
                  'File ${i + 1}–${j + 1}',
                ),
              ),
            ),
          )
        : _regular;
    for (final root in roots) {
      _indexFolder(root);
    }
  }

  void _indexFolder(Resource parent) {
    for (final item in parent.children!) {
      if (item.folder) {
        _indexFolder(item);
      } else {
        files[item.id] = (parent: parent, file: item);
      }
    }
  }

  final DemoMode mode;
  final bool autumn;
  late final List<Resource> roots;
  final files = <String, ({Resource parent, Resource file})>{};
  bool _folderFailed = false;
  bool _saveFailed = false;

  Set<String> get initialExpansion =>
      mode == DemoMode.large ? roots.map((item) => item.id).toSet() : {'d-art'};

  final _owners = <String, Member?>{};
  Member? owner(String id) => _owners.containsKey(id)
      ? _owners[id]
      : members[(id == 'f-splash') != autumn ? 1 : 0];

  Future<List<Resource>> children(Resource item) async {
    if (mode != DemoMode.large) {
      await Future<void>.delayed(const Duration(milliseconds: 230));
    }
    if (mode == DemoMode.folder && !_folderFailed) {
      _folderFailed = true;
      throw StateError('Simulated directory failure');
    }
    return item.children!;
  }

  Future<List<Member>> search(String query) async {
    final ms =
        mode == DemoMode.search && (query == '张' || query.toLowerCase() == 'z')
        ? 600
        : 80;
    await Future<void>.delayed(Duration(milliseconds: ms));
    return members.where((person) => person.matches(query)).toList();
  }

  Future<void> save(String fileId, Member? owner) async {
    final fail = mode == DemoMode.save && !_saveFailed;
    _saveFailed = true;
    await Future<void>.delayed(const Duration(milliseconds: 950));
    if (fail) throw StateError('Simulated save failure for $fileId');
    _owners[fileId] = owner;
  }
}
