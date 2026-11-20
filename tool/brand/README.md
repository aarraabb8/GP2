# Brand sources

Single source of truth for the JordanSide logo and passport stamps.

- `logo.py` — logo geometry on a 100-unit grid; writes every logo SVG to
  `assets/brand/svg/` (`python3 tool/brand/logo.py`). The Flutter painter
  `lib/core/brand/js_logo_geometry.g.dart` and the Figma "Logo/*" components
  use the same numbers.
- `stamps.py` — passport regions, stamps, achievements and the line-art
  illustration for each stamp. Generated Dart:
  `lib/features/passport/data/passport_catalog.g.dart` and
  `lib/features/passport/widgets/stamp_art.g.dart`; also mirrored by the seed
  in `supabase/migrations/20261119000000_digital_passport.sql`.

Palette: Basalt #141615 · Limestone #F6F4EF · Olive #2E473B · Brass #C59B5F
(brass text on light grounds uses #7E5F33 for contrast).
