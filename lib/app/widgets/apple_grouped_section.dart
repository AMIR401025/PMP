import 'package:flutter/material.dart';
import 'package:pmpp/core/theme/app_theme.dart';

/// Apple HIG `InsetGrouped` rounded container section with subtle 0.5px
/// hairline dividers between rows.
class AppleGroupedSection extends StatelessWidget {
  const AppleGroupedSection({
    super.key,
    this.header,
    this.footer,
    required this.children,
  });

  final String? header;
  final String? footer;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final b = Theme.of(context).brightness;
    final secondary = AppTheme.secondaryText(b);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (header != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: 16,
              end: 16,
              bottom: 6,
            ),
            child: Text(
              header!,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: secondary,
              ),
            ),
          ),
        Material(
          color: AppTheme.surface(b),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: AppTheme.hairline(b), width: 0.6),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: _withHairlines(children, AppTheme.hairline(b)),
          ),
        ),
        if (footer != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: 16,
              end: 16,
              top: 6,
            ),
            child: Text(
              footer!,
              style: TextStyle(
                fontSize: 12,
                color: secondary,
              ),
            ),
          ),
      ],
    );
  }

  List<Widget> _withHairlines(List<Widget> items, Color dividerColor) {
    if (items.isEmpty) return const [];
    final out = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      out.add(items[i]);
      if (i < items.length - 1) {
        out.add(
          Divider(
            height: 0.6,
            thickness: 0.6,
            indent: 16,
            color: dividerColor,
          ),
        );
      }
    }
    return out;
  }
}
