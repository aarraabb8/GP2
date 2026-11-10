import 'package:flutter/material.dart';

const gpCream = Color(0xFFF8F5EE);
const gpInk = Color(0xFF292724);
const gpClay = Color(0xFFB75A3C);
const gpSoft = Color(0xFF8B857B);
const gpLine = Color(0xFFE7DED0);
const gpGreen = Color(0xFFE4EEDC);
void gpOpen(BuildContext context, Widget screen) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
void gpNotice(BuildContext context, String message) => ScaffoldMessenger.of(
  context,
).showSnackBar(SnackBar(content: Text(message)));
Widget gpPhoto(String path, {double height = 140}) => Image.asset(
  path,
  height: height,
  width: double.infinity,
  fit: BoxFit.cover,
  errorBuilder: (_, __, ___) => Container(
    height: height,
    color: gpLine,
    alignment: Alignment.center,
    child: const Icon(Icons.landscape_outlined, color: gpSoft, size: 45),
  ),
);
Widget gpTitle(String text, {double size = 23}) => Text(
  text,
  style: TextStyle(
    fontFamily: 'Georgia',
    fontWeight: FontWeight.bold,
    fontSize: size,
    color: gpInk,
  ),
);
Widget gpText(
  String text, {
  double size = 12,
  Color color = gpInk,
  FontWeight weight = FontWeight.normal,
}) => Text(
  text,
  style: TextStyle(fontSize: size, color: color, fontWeight: weight),
);
Widget gpChip(String text, {bool selected = false, VoidCallback? onTap}) =>
    InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? gpInk : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: selected ? gpInk : gpLine),
        ),
        child: gpText(text, size: 11, color: selected ? Colors.white : gpInk),
      ),
    );
Widget gpButton(String label, VoidCallback onTap, {bool outline = false}) =>
    SizedBox(
      width: double.infinity,
      height: 44,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: outline ? Colors.white : gpInk,
          foregroundColor: outline ? gpInk : Colors.white,
          side: outline ? const BorderSide(color: gpLine) : null,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          elevation: 0,
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
    );

class GpPage extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final Widget? bottom;
  final bool back;
  const GpPage({
    super.key,
    required this.title,
    required this.children,
    this.bottom,
    this.back = true,
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: gpCream,
    appBar: AppBar(
      backgroundColor: gpCream,
      centerTitle: true,
      elevation: 0,
      automaticallyImplyLeading: false,
      leading: back
          ? IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.chevron_left, color: gpInk),
            )
          : null,
      title: Text(title, style: const TextStyle(fontSize: 12, color: gpInk)),
      toolbarHeight: 52,
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        children: children,
      ),
    ),
    bottomNavigationBar: bottom == null
        ? null
        : SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
              child: bottom!,
            ),
          ),
  );
}

class GpReviewCard extends StatelessWidget {
  final String name, comment;
  const GpReviewCard({super.key, required this.name, required this.comment});
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 9),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: gpLine),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const CircleAvatar(
              radius: 16,
              backgroundColor: gpLine,
              child: Text('SK', style: TextStyle(color: gpClay, fontSize: 10)),
            ),
            const SizedBox(width: 9),
            Expanded(child: gpText(name, weight: FontWeight.bold)),
            gpText('Oct 2026', size: 10, color: gpSoft),
          ],
        ),
        const SizedBox(height: 8),
        gpText('★ 5.0', color: gpClay),
        const SizedBox(height: 6),
        gpText(comment),
      ],
    ),
  );
}
