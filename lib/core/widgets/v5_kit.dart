import 'package:flutter/material.dart';

import '../theme/js_colors.dart';
import '../theme/js_typography.dart';
import 'js_image.dart';

/// Figma V5 component kit: badges, cards, photo tiles, notices, phase
/// banners and rows shared by the V5 screens. Colours always come from the
/// active [JsColors] so every piece works in light and dark mode.

/// Photos bundled with the app (Figma V5 imagery keys).
abstract final class JsImages {
  static const petra = 'assets/images/discover/petra_siq.png';
  static const rum = 'assets/images/discover/wadi_rum_dunes.png';
  static const camp = 'assets/images/discover/wadi_rum_camp.png';
  static const desert = 'assets/images/discover/desert_safari.png';
  static const food = 'assets/images/discover/jordan_food.png';
  static const dana = 'assets/images/discover/dana_village.png';
  static const ajloun = 'assets/images/discover/ajloun_forest.png';
  static const deadSea = 'assets/images/discover/dead_sea.png';
  static const mujib = 'assets/images/discover/mujib_siq.png';
  static const guide = 'assets/images/discover/guide.png';
  static const amman = 'assets/images/redesign/amman_limestone.jpg';
  static const amra = 'assets/images/redesign/qusayr_amra.jpg';
  static const salt = 'assets/images/redesign/salt_courtyard.jpg';

  /// Photo for a Passport region, or null when the app has no photo of that
  /// place (better an honest coloured tile than another town's photo).
  static String? forRegion(String regionId) => switch (regionId) {
        'amman' => amman,
        'ajloun' => ajloun,
        'petra' => petra,
        'wadirum' => rum,
        'deadsea' => deadSea,
        _ => null,
      };

  /// Best photo for a free-text town or region name.
  static String forPlace(String name) {
    final n = name.toLowerCase();
    if (n.contains('petra') || n.contains('musa') || n.contains('بترا')) return petra;
    if (n.contains('rum') || n.contains('رم')) return rum;
    if (n.contains('dana') || n.contains('ضانا') || n.contains('king')) return dana;
    if (n.contains('ajloun') || n.contains('عجلون') || n.contains('north')) return ajloun;
    if (n.contains('dead') || n.contains('ميت')) return deadSea;
    if (n.contains('mujib') || n.contains('موجب')) return mujib;
    if (n.contains('salt') || n.contains('سلط')) return salt;
    if (n.contains('amra') || n.contains('east') || n.contains('عمرة')) return amra;
    if (n.contains('aqaba') || n.contains('عقبة')) return desert;
    if (n.contains('food') || n.contains('cook') || n.contains('أكل')) return food;
    return amman;
  }
}

enum JsTone { neutral, brand, success, warning, danger, info }

({Color fg, Color bg}) jsToneColors(BuildContext context, JsTone tone) {
  final c = context.js;
  final dark = Theme.of(context).brightness == Brightness.dark;
  return switch (tone) {
    JsTone.neutral => (fg: c.textSecondary, bg: c.surfaceAlt),
    JsTone.brand => (fg: c.textBrand, bg: c.oliveTint),
    JsTone.success => (fg: c.success, bg: c.successBg),
    JsTone.warning => (fg: c.warning, bg: c.warningBg),
    JsTone.danger => (fg: c.danger, bg: c.dangerBg),
    JsTone.info => (
        fg: dark ? const Color(0xFF9AB7D4) : const Color(0xFF3C5A78),
        bg: dark ? const Color(0xFF1D2733) : const Color(0xFFE1E8EF),
      ),
  };
}

/// Status pill with a leading dot (Figma Badge). Colour is never the only
/// signal: the label always says the state.
class JsBadge extends StatelessWidget {
  const JsBadge(this.label, {super.key, this.tone = JsTone.neutral, this.icon});
  final String label;
  final JsTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = jsToneColors(context, tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: t.bg, borderRadius: BorderRadius.circular(JsRadius.pill)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null)
          Icon(icon, size: 12, color: t.fg)
        else
          Container(width: 6, height: 6, decoration: BoxDecoration(color: t.fg, shape: BoxShape.circle)),
        const SizedBox(width: 5),
        Flexible(child: JsLabel(label, role: JsText.labelM, color: t.fg, maxLines: 1)),
      ]),
    );
  }
}

/// Bordered surface card with optional tap.
class JsCard extends StatelessWidget {
  const JsCard({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(14), this.color, this.borderColor, this.radius = JsRadius.xl});
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? color, borderColor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Material(
      color: color ?? c.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius), side: BorderSide(color: borderColor ?? c.border)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
    );
  }
}

/// Rounded photo from a bundled asset or a web address. [overlay] is drawn over a bottom scrim in light text
/// (Figma text/on-image).
class JsPhoto extends StatelessWidget {
  const JsPhoto(this.asset, {super.key, this.height, this.width, this.radius = JsRadius.xl, this.overlay, this.semanticLabel});
  final String asset;
  final double? height, width;
  final double radius;
  final Widget? overlay;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final img = Image(
      image: jsImageProvider(asset),
      fit: BoxFit.cover,
      width: width,
      height: height,
      semanticLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
      errorBuilder: (_, __, ___) => ColoredBox(color: context.js.surfaceAlt),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        height: height,
        width: width,
        child: overlay == null
            ? img
            : Stack(fit: StackFit.expand, children: [
                img,
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x00000000), Color(0xB3141615)],
                      stops: [0.35, 1],
                    ),
                  ),
                ),
                Padding(padding: const EdgeInsets.all(12), child: Align(alignment: AlignmentDirectional.bottomStart, child: overlay)),
              ]),
      ),
    );
  }
}

/// Light text for use on photos.
const Color jsOnImage = Color(0xFFF6F4EF);

/// Notice / banner (Figma notice). [action] renders a text button.
class JsNotice extends StatelessWidget {
  const JsNotice({super.key, required this.title, this.text, this.tone = JsTone.info, this.icon, this.action, this.onAction});
  final String title;
  final String? text;
  final JsTone tone;
  final IconData? icon;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final t = jsToneColors(context, tone);
    final box = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: t.bg, borderRadius: BorderRadius.circular(JsRadius.xl)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon ?? Icons.info_outline, size: 20, color: t.fg),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            JsLabel(title, role: JsText.labelL, color: t.fg),
            if (text != null) ...[const SizedBox(height: 2), JsLabel(text!, role: JsText.bodyS, color: context.js.textSecondary)],
            if (action != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: InkWell(onTap: onAction, child: JsLabel(action!, role: JsText.labelL, color: t.fg)),
              ),
          ]),
        ),
      ]),
    );
    if (action == null || onAction == null) return box;
    // The box looks like one button, so a tap anywhere on it counts.
    return GestureDetector(onTap: onAction, behavior: HitTestBehavior.opaque, excludeFromSemantics: true, child: box);
  }
}

/// "PHASE n · …" banner on screens whose function waits for a later phase.
class JsPhaseBanner extends StatelessWidget {
  const JsPhaseBanner(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) {
    final t = jsToneColors(context, JsTone.info);
    return Container(
      width: double.infinity,
      color: t.bg,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(children: [
        Icon(Icons.info_outline, size: 16, color: t.fg),
        const SizedBox(width: 8),
        Expanded(child: JsLabel(text, role: JsText.labelM, color: t.fg)),
      ]),
    );
  }
}

/// Icon + text line (Figma iconLine).
class JsIconLine extends StatelessWidget {
  const JsIconLine(this.icon, this.text, {super.key, this.color});
  final IconData icon;
  final String text;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Row(children: [
      Icon(icon, size: 16, color: c.textTertiary),
      const SizedBox(width: 6),
      Expanded(child: JsLabel(text, role: JsText.bodyS, color: color ?? c.textSecondary, maxLines: 2)),
    ]);
  }
}

/// Key / value row (Figma kv).
class JsKeyValue extends StatelessWidget {
  const JsKeyValue(this.label, this.value, {super.key, this.icon, this.divider = true});
  final String label, value;
  final IconData? icon;
  final bool divider;
  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(border: divider ? Border(bottom: BorderSide(color: c.border)) : null),
      child: Row(children: [
        if (icon != null) ...[Icon(icon, size: 18, color: c.textTertiary), const SizedBox(width: 10)],
        JsLabel(label, role: JsText.bodyM, color: c.textSecondary),
        const SizedBox(width: 12),
        Expanded(child: JsLabel(value, role: JsText.labelL, align: TextAlign.end, maxLines: 2)),
      ]),
    );
  }
}

/// Initials avatar.
class JsAvatar extends StatelessWidget {
  const JsAvatar(this.name, {super.key, this.size = 40, this.asset});
  final String name;
  final double size;
  final String? asset;
  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final parts = name.replaceAll(RegExp('[\u2066-\u2069]'), '').trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    final initials = parts.isEmpty ? '?' : parts.take(2).map((s) => s.characters.first.toUpperCase()).join();
    if (asset != null) {
      return ClipOval(child: Image(image: jsImageProvider(asset!), errorBuilder: (_, __, ___) => ColoredBox(color: c.oliveTint), width: size, height: size, fit: BoxFit.cover));
    }
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.oliveTint, shape: BoxShape.circle),
      child: Text(initials, style: JsType.of(context, JsText.labelL, color: c.textBrand)),
    );
  }
}

/// Horizontal list with a fixed height.
class JsHScroll extends StatelessWidget {
  const JsHScroll({super.key, required this.height, required this.children, this.padding = EdgeInsets.zero});
  final double height;
  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: padding,
          itemCount: children.length,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (_, i) => children[i],
        ),
      );
}

/// Margin of a message on a page that has its main button fixed at the bottom,
/// so the message never covers that button.
const jsAboveButton = EdgeInsets.fromLTRB(16, 8, 16, 88);

/// Progress bar in brand colours.
class JsProgress extends StatelessWidget {
  const JsProgress(this.value, {super.key, this.color});
  final double value;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return ClipRRect(
      borderRadius: BorderRadius.circular(JsRadius.pill),
      // The sentence beside the bar says it in words.
      child: ExcludeSemantics(
        child: LinearProgressIndicator(
          value: value.clamp(0, 1),
          minHeight: 6,
          backgroundColor: c.surfaceAlt,
          color: color ?? c.primary,
        ),
      ),
    );
  }
}

/// Max-width wrapper so phone layouts stay readable on wide web windows.
class JsReadableWidth extends StatelessWidget {
  const JsReadableWidth({super.key, required this.child, this.maxWidth = 720});
  final Widget child;
  final double maxWidth;
  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth), child: child),
      );
}

/// Isolates user or catalogue text (e.g. an English plan title) so it keeps
/// its own direction inside Arabic UI (Unicode FSI … PDI).
String bidi(String text) => '\u2068$text\u2069';

/// Region tile: photo when we have one, otherwise a tile in the region's ink.
class JsRegionTile extends StatelessWidget {
  const JsRegionTile({super.key, required this.photo, required this.ink, required this.title, required this.subtitle, required this.height});
  final String? photo;
  final Color ink;
  final String title, subtitle;
  final double height;

  @override
  Widget build(BuildContext context) {
    final overlay = Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      JsLabel(title, role: JsText.title, color: jsOnImage, maxLines: 2),
      JsLabel(subtitle, role: JsText.bodyS, color: jsOnImage),
    ]);
    if (photo != null) return JsPhoto(photo!, height: height, overlay: overlay, semanticLabel: title);
    return Container(
      height: height,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(JsRadius.xl),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(ink, const Color(0xFF141615), 0.15)!, Color.lerp(ink, const Color(0xFF141615), 0.55)!],
        ),
      ),
      child: Stack(children: [
        const PositionedDirectional(top: 0, end: 0, child: Icon(Icons.landscape_outlined, color: Color(0x99F6F4EF))),
        Align(alignment: AlignmentDirectional.bottomStart, child: overlay),
      ]),
    );
  }
}

/// "Sat 13 Dec" / "السبت 13 ديسمبر" with Western digits in both languages, as
/// everywhere else in the app (Material's Arabic dates use Arabic-Indic digits,
/// which the display font does not draw). Adds the year when it is not this
/// year, and the time when [time] is true.
String jsDate(BuildContext context, DateTime d, {bool time = false}) {
  const en = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const ar = ['الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
  const mEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  const mAr = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
  final rtl = context.isRtl;
  var out = '${(rtl ? ar : en)[d.weekday - 1]} ${d.day} ${(rtl ? mAr : mEn)[d.month - 1]}';
  if (d.year != DateTime.now().year) out += ' ${d.year}';
  if (time) out += ' · ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  return out;
}

/// "13 Dec" / "13 ديسمبر" with Western digits (see [jsDate]).
String jsShortDate(BuildContext context, DateTime d) {
  const mEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  const mAr = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
  return '${d.day} ${(context.isRtl ? mAr : mEn)[d.month - 1]}';
}

/// Arabic count phrase with the right number form: 1 → [one], 2 → [two],
/// 3–10 → "n [few]", otherwise "n [many]".
String arCount(int n, {required String one, required String two, required String few, required String many}) => switch (n) {
      1 => one,
      2 => two,
      >= 3 && <= 10 => '$n $few',
      _ => '$n $many',
    };

/// "1 place" / "3 places" / "مكان واحد" / "3 أماكن".
String jsPlaces(BuildContext context, int n) => context.isRtl
    ? arCount(n, one: 'مكان واحد', two: 'مكانان', few: 'أماكن', many: 'مكانًا')
    : '$n ${n == 1 ? 'place' : 'places'}';

/// "JOD 70" / "70 د.أ" for the current language.
String jodText(BuildContext c, String amount) => c.isRtl ? '$amount د.أ' : 'JOD $amount';
