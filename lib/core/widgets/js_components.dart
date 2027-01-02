import 'package:flutter/material.dart';

import '../theme/js_colors.dart';
import '../theme/js_typography.dart';
import 'heritage.dart';
import 'js_back_button.dart';

extension JsTranslate on BuildContext {
  /// Returns [ar] in Arabic (RTL) layouts and [en] otherwise. Every
  /// user-facing string passes both; [ar] is null only for text that is
  /// the same in both languages (brand and proper names) or for data that
  /// has no Arabic yet, which then shows in English.
  String tr(String en, [String? ar]) => (isRtl && ar != null) ? ar : en;
}

/// Search entry from Figma component "Search Field" (Default / Active,
/// Direction LTR / RTL). Direction follows the ambient [Directionality].
class JsSearchBar extends StatelessWidget {
  const JsSearchBar({
    super.key,
    required this.hint,
    this.onTap,
    this.onFilter,
  });

  final String hint;
  final VoidCallback? onTap;
  final VoidCallback? onFilter;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(JsRadius.lg),
        side: BorderSide(color: c.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(JsRadius.lg),
        onTap: onTap,
        child: SizedBox(
          height: 52,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: 14, end: 8),
            child: Row(
              children: [
                Icon(Icons.search, size: 20, color: c.textSecondary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    hint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: JsType.of(context, JsText.bodyM,
                        color: c.textTertiary),
                  ),
                ),
                Semantics(
                  button: true,
                  label: context.tr('Filters', 'الفلاتر'),
                  child: InkWell(
                    onTap: onFilter ?? onTap,
                    borderRadius: BorderRadius.circular(JsRadius.md),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: c.primary,
                        borderRadius: BorderRadius.circular(JsRadius.md),
                      ),
                      child: Icon(Icons.tune, size: 18, color: c.textOnBrand),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Brass rule + caps label ("EDITOR'S PICK · THIS WEEK").
class JsKicker extends StatelessWidget {
  const JsKicker(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(width: 18, height: 1.5, color: context.js.accent),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              text,
              style: JsType.of(context, JsText.caps,
                  color: context.js.textAccent),
            ),
          ),
        ],
      );
}

/// Section title with an optional trailing action ("See all").
class JsSectionHeader extends StatelessWidget {
  const JsSectionHeader({
    super.key,
    required this.title,
    this.action,
    this.onAction,
  });

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(child: JsLabel(title, role: JsText.h3)),
          if (action != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Text(
                action!,
                style: JsType.of(context, JsText.labelL,
                    color: context.js.textBrand),
              ),
            ),
        ],
      );
}

/// Square, bordered 44×44 control used for back, notifications, trailing.
class JsIconTile extends StatelessWidget {
  const JsIconTile({
    super.key,
    required this.icon,
    required this.onTap,
    required this.label,
    this.badge = false,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String label;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(JsRadius.lg),
          side: BorderSide(color: c.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(JsRadius.lg),
          onTap: onTap,
          child: SizedBox.square(
            dimension: 44,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(icon, size: 22, color: c.textPrimary),
                if (badge)
                  PositionedDirectional(
                    top: 10,
                    end: 9,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: c.accent,
                        shape: BoxShape.circle,
                        border: Border.all(color: c.surface, width: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Top bar from the redesigned screens: back tile · centred title ·
/// optional trailing tile. Back points right in RTL.
class JsTopBar extends StatelessWidget implements PreferredSizeWidget {
  const JsTopBar({
    super.key,
    required this.title,
    this.trailing,
    this.onBack,
  });

  final String title;
  final Widget? trailing;
  final VoidCallback? onBack;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    return Material(
      color: context.js.canvas,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 64,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                if (canPop || onBack != null)
                  JsBackButton(onPressed: onBack)
                else
                  const SizedBox(width: 44),
                Expanded(
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: JsType.of(context, JsText.title),
                  ),
                ),
                SizedBox(width: 44, child: trailing),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A short message for the page of [context]. When the page has its main
/// button fixed at the bottom (a [JsCtaBar]) the message lies above it, so the
/// button can be pressed again at once.
SnackBar jsMessage(BuildContext context, String text) {
  double? bar;
  void look(Element e) {
    if (bar != null) return;
    if (e.widget is JsCtaBar) {
      final box = e.findRenderObject();
      if (box is RenderBox && box.hasSize) bar = box.size.height;
      return;
    }
    e.visitChildren(look);
  }

  final page = ModalRoute.of(context)?.subtreeContext;
  if (page is Element) look(page);
  return SnackBar(
    content: Text(text),
    behavior: bar == null ? null : SnackBarBehavior.floating,
    margin: bar == null ? null : EdgeInsets.fromLTRB(16, 8, 16, bar! + 12),
  );
}

/// Fixed bottom action bar (Figma "CTA bar").
class JsCtaBar extends StatelessWidget {
  const JsCtaBar({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}

/// Pill chip with a check when selected (Figma "Chip").
class JsChip extends StatelessWidget {
  const JsChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? c.primary : c.surface,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? c.primary : c.border),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected) ...[
                    Icon(Icons.check, size: 14, color: c.textOnBrand),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    label,
                    style: JsType.of(context, JsText.labelM,
                        color: selected ? c.textOnBrand : c.textPrimary),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dark olive feature tile with mashrabiya stars (Figma "AI Trip planner").
class JsFeatureTile extends StatelessWidget {
  const JsFeatureTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    const ivory = JsColors.limestone;
    return Material(
      color: c.ablaqDark,
      borderRadius: BorderRadius.circular(JsRadius.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            PositionedDirectional(
              end: -40,
              top: -28,
              child: MashrabiyaStar(size: 120, color: c.accent),
            ),
            PositionedDirectional(
              end: -15,
              top: -3,
              child: MashrabiyaStar(size: 70, color: c.accent),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  AstrolabeRing(
                    size: 44,
                    color: c.accent,
                    pointer: false,
                    child: Icon(Icons.auto_awesome, size: 20, color: c.accent),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: JsType.of(context, JsText.h3, color: ivory)
                              .copyWith(
                            fontFamily:
                                context.isRtl ? JsFonts.ui : null,
                            fontSize: context.isRtl ? 17 : null,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: JsType.of(context, JsText.bodyS,
                              color: ivory.withValues(alpha: 0.82)),
                        ),
                      ],
                    ),
                  ),
                  JsForwardIcon(color: ivory),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
