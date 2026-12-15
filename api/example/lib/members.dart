import 'package:material_ui/material_ui.dart';

import 'gallery.dart';

class Member {
  const Member(
    this.id,
    this.zh,
    this.en,
    this.teamZh,
    this.teamEn,
    this.tint, {
    this.active = true,
  });
  final String id, zh, en, teamZh, teamEn;
  final Color tint;
  final bool active;

  String name(BuildContext context) => context.t(zh, en);
  String team(BuildContext context) => context.t(teamZh, teamEn);
  String label(BuildContext context) => '${name(context)} · ${team(context)}';
  bool matches(String query) => '$zh $en $teamZh $teamEn'
      .toLowerCase()
      .contains(query.trim().toLowerCase());
}

const members = [
  Member('p-01', '林静', 'Lin Jing', '产品组', 'Product', Color(0xff157b66)),
  Member('p-02', '王川', 'Wang Chuan', '运营组', 'Operations', Color(0xffbb5723)),
  Member('p-03', '张伟', 'Zhang Wei', '研发组', 'Engineering', Color(0xff305fc6)),
  Member('p-04', '张伟', 'Zhang Wei', '设计组', 'Design', Color(0xff8146b7)),
  Member(
    'p-05',
    '张伟',
    'Zhang Wei',
    '已停用',
    'Inactive',
    Color(0xff677081),
    active: false,
  ),
  Member('p-06', '陈可', 'Chen Ke', '设计组', 'Design', Color(0xffb34780)),
  Member('p-07', '李悠', 'Li You', '产品组', 'Product', Color(0xff157b66)),
  Member('p-08', '苏海', 'Su Hai', '研发组', 'Engineering', Color(0xff305fc6)),
  Member('p-09', '张宁', 'Zhang Ning', '运营组', 'Operations', Color(0xff157b66)),
];

class MemberRow extends StatelessWidget {
  const MemberRow(this.member, {super.key});
  final Member member;

  @override
  Widget build(BuildContext context) {
    final dark = context.dark;
    final tint = member.tint;
    return Row(
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: tint.withValues(alpha: dark ? 0.38 : 0.13),
          ),
          child: Text(
            member.name(context)[0],
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: dark ? Color.lerp(tint, Colors.white, .7) : tint,
            ),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: member.name(context)),
                TextSpan(
                  text: '   ${member.team(context)}',
                  style: TextStyle(fontSize: 12, color: context.c.muted),
                ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
