import 'package:flutter/material.dart';
import '/custom_code/services/guide_ui_localization.dart';
import 'sv_design.dart';

/// A compact, accessible tap-to-expand guide row. No content is shown at first.
class SvGuideDisclosure extends StatelessWidget {
  const SvGuideDisclosure({
    super.key,
    required this.title,
    this.detail,
    this.body,
  }) : assert(detail != null || body != null);

  final String title;
  final String? detail;
  final Widget? body;

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      key: PageStorageKey<String>('guide-$title'),
      tilePadding: const EdgeInsets.symmetric(horizontal: 2),
      childrenPadding: const EdgeInsets.fromLTRB(2, 0, 2, 12),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      expandedAlignment: Alignment.centerLeft,
      dense: true,
      minTileHeight: 48,
      shape: const Border(bottom: BorderSide(color: Sv.line)),
      collapsedShape: const Border(bottom: BorderSide(color: Sv.line)),
      iconColor: Sv.purple,
      collapsedIconColor: Sv.muted,
      title: Tooltip(
        message: title,
        child: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Sv.label.copyWith(color: Sv.ink, fontSize: 14),
        ),
      ),
      children: [
        Builder(
          builder: (bodyContext) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => ExpansibleController.of(bodyContext).collapse(),
            child: SizedBox(
              width: double.infinity,
              child: body ?? Text(detail!, style: Sv.caption.copyWith(height: 1.6)),
            ),
          ),
        ),
      ],
    );
  }
}

class SvGuideList extends StatelessWidget {
  const SvGuideList(this.sections,
      {super.key, this.hideLeadingIcons = false});
  final bool hideLeadingIcons;

  String _display(String text) => hideLeadingIcons
      ? text.replaceAll(
          RegExp(
            r'^[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}\u{FE0F}\u{200D}]+[ \t]*',
            unicode: true,
            multiLine: true,
          ),
          '',
        )
      : text;
  final List<GuideSection> sections;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final item in sections)
            SvGuideDisclosure(title: _display(item.title), detail: _display(item.detail)),
        ],
      );
}
