import 'package:flutter/material.dart';

import '../../provider/provider_workspace_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/demo/demo_bar.dart';
import '../../../core/demo/demo_mode.dart';
import '../../../core/theme/app_settings.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../activities/screens/group_screens.dart';
import '../../authentication/screens/welcome_screen.dart';
import '../../bookings/data/booking_store.dart';
import '../../bookings/screens/my_bookings_screen.dart';
import '../../discover/widgets/discover_widgets.dart';
import '../../emergency/emergency_screen.dart';
import '../../guides_providers/widgets/guides_widgets.dart';
import '../../notifications/screens/notifications_screen.dart';
import '../../discover/screens/saved_screen.dart';
import '../../missions/screens/offline_maps_screen.dart';
import '../../missions/screens/sync_status_screen.dart';
import '../../missions/screens/trip_history_screen.dart';
import '../../missions/widgets/mission_entry.dart';
import '../../suggest_place/suggest_place_screen.dart';
import '../../../core/widgets/js_back_button.dart';
import '../../../core/widgets/v5_kit.dart';
import 'profile_settings_screens.dart';

/// Profile tab (Figma page 23, PR1): identity, your activity, then the three
/// settings sections — 1 · Account security, 2 · Support & about,
/// 3 · Appearance & language — and a separate Log out with confirmation.
///
/// In demo mode it shows the local demo identity and "Exit demo" instead of a
/// real sign-out; it never touches Supabase while demo mode is active.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  ({String name, String subtitle, bool demo}) _identity(BuildContext context) {
    if (DemoMode.isActive || kDemoOnlyBuild) {
      return (
        name: context.tr('Demo explorer', 'مستكشف تجريبي'),
        subtitle: context.tr('Local demo account · not signed in', 'حساب تجريبي محلي · غير مسجّل الدخول'),
        demo: true,
      );
    }
    final user = Supabase.instance.client.auth.currentUser;
    final meta = user?.userMetadata ?? const {};
    final first = (meta['first_name'] ?? '').toString().trim();
    final last = (meta['last_name'] ?? '').toString().trim();
    final full = '$first $last'.trim();
    return (
      name: full.isEmpty ? context.tr('Traveller', 'مسافر') : full,
      subtitle: user?.email ?? '',
      demo: false,
    );
  }

  Future<void> _logOut(BuildContext context, {required bool demo}) async {
    // The root navigator: Profile lives inside a tab's own navigator.
    final navigator = Navigator.of(context, rootNavigator: true);
    final messenger = ScaffoldMessenger.of(context);
    if (demo) {
      exitDemo(navigator);
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        icon: Icon(Icons.logout, color: context.js.danger),
        title: Text(context.tr('Log out of JordanSide?', 'تسجيل الخروج من JordanSide؟')),
        content: Text(context.tr(
          'You can log back in at any time. Bookings saved only on this device stay here.',
          'يمكنك تسجيل الدخول مجددًا في أي وقت. تبقى الحجوزات المحفوظة على هذا الجهاز هنا.',
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('Cancel', 'إلغاء')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: context.js.danger),
            child: Text(context.tr('Log out', 'تسجيل الخروج')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await Supabase.instance.client.auth.signOut();
    } on AuthException catch (error) {
      // Offline, the device is already signed out; only telling the server
      // failed. Staying here would show an account that is gone.
      if (Supabase.instance.client.auth.currentSession != null) {
        messenger.showSnackBar(SnackBar(content: Text(error.message)));
        return;
      }
    }
    await BookingStore.forgetCopies();
    navigator.pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const WelcomeScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final settings = AppSettings.instance;
    final me = _identity(context);
    final initials = me.name
        .split(' ')
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();

    return Scaffold(
      backgroundColor: c.canvas,
      bottomNavigationBar: DiscoverNav(selected: 4, onTap: (_) {}),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: settings,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            children: [
              Row(children: [
                if (Navigator.of(context).canPop()) ...[const JsBackButton(), const SizedBox(width: 12)],
                Expanded(child: JsLabel(context.tr('Account', 'الحساب'), role: JsText.h2)),
              ]),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: c.oliveTint,
                  borderRadius: BorderRadius.circular(JsRadius.xl),
                  border: Border.all(color: c.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: c.borderBrass),
                      ),
                      child: JsLabel(initials, role: JsText.h3, color: c.textOnBrand),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          JsLabel(me.name, role: JsText.h2, maxLines: 1),
                          const SizedBox(height: 2),
                          JsLabel(me.subtitle, role: JsText.bodyS, color: c.textSecondary),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              JsCard(
                color: c.oliveTint,
                borderColor: c.primary,
                onTap: () => gpOpen(context, const SuggestPlaceScreen()),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    Icon(Icons.add_location_alt_outlined, color: c.textBrand),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        JsLabel(context.tr('Suggest a place', 'اقترح مكانًا'), role: JsText.title),
                        JsLabel(context.tr('Know a good place we don’t have?', 'بتعرف مكان حلو مش موجود عنا؟'), role: JsText.bodyS, color: c.textSecondary),
                      ]),
                    ),
                    JsForwardIcon(color: c.textSecondary),
                  ]),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(onPressed: () => gpOpen(context, const MySuggestionsScreen()), child: Text(context.tr('My suggestions', 'اقتراحاتي'))),
                  ),
                ]),
              ),
              const SizedBox(height: 12),
              Material(
                color: JsColors.basalt,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(JsRadius.xl), side: BorderSide(color: c.borderBrass)),
                child: InkWell(
                  borderRadius: BorderRadius.circular(JsRadius.xl),
                  onTap: () => Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(builder: (_) => const ProviderWorkspaceScreen())),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(children: [
                      const Icon(Icons.wb_sunny_outlined, color: JsColors.brass),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          JsLabel(context.tr('Switch to provider mode', 'التحويل إلى وضع المزوّد'), role: JsText.labelL, color: JsColors.limestone),
                          JsLabel(context.tr('Your listings, sessions and earnings', 'عروضك وجلساتك وأرباحك'), role: JsText.bodyS, color: const Color(0xFFC9C6BD)),
                        ]),
                      ),
                      const Icon(Icons.chevron_right, color: JsColors.brass),
                    ]),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _section(context, [
                _row(context, Icons.confirmation_number_outlined, context.tr('Guide bookings and refunds', 'حجوزات المرشدين والمبالغ المستردة'),
                    () => gpOpen(context, const MyBookingsScreen())),
                _row(context, Icons.luggage_outlined, context.tr('My plans and bookings', 'خططي وحجوزاتي'),
                    () => openDiscoverTab(context, 3, current: 4)),
                _row(context, Icons.favorite_border, context.tr('Saved places', 'الأماكن المحفوظة'),
                    () => gpOpen(context, const SavedScreen())),
                _row(context, Icons.map_outlined, context.tr('Offline maps', 'خرائط بدون نت'),
                    () => gpOpen(context, const OfflineMapsScreen()),
                    subtitle: context.tr('Use them with no signal', 'استخدمها بدون شبكة')),
                _row(context, Icons.photo_library_outlined, context.tr('Trip history and private photos', 'سجل الرحلات والصور الخاصة'),
                    () => gpOpen(context, const TripHistoryScreen())),
                // Joining needs the server; the demo has its own roles.
                if (!me.demo)
                  _row(context, Icons.handshake_outlined, context.tr('Join as a guide, cook or driver', 'انضم كمرشد أو طبّاخ أو سائق'),
                      () => openProviderSignup(context)),
                if (!me.demo)
                  _row(context, Icons.groups_2_outlined, context.tr('My group and its activities', 'قروبي وفعالياته'),
                      () => gpOpen(context, const MyGroupScreen()),
                      subtitle: context.tr('For hiking, cycling and camping groups', 'لقروبات الهايكنج والبسكليتات والتخييم')),
                _row(context, Icons.cloud_sync_outlined, context.tr('Offline & sync', 'دون اتصال والمزامنة'),
                    () => gpOpen(context, const SyncStatusScreen()),
                    subtitle: missionsSummary(context)),
                _row(context, Icons.notifications_none, context.tr('Notifications', 'الإشعارات'),
                    () => gpOpen(context, const NotificationsScreen())),

                _row(context, Icons.sos_outlined, context.tr('Emergency', 'الطوارئ'),
                    () => gpOpen(context, const EmergencyScreen()), danger: true, chevron: true),
              ]),
              const SizedBox(height: 22),
              JsKicker(context.tr('1 · ACCOUNT SECURITY', '1 · أمان الحساب')),
              const SizedBox(height: 10),
              _section(context, [
                _row(context, Icons.person_outline, context.tr('Edit profile', 'تعديل الملف الشخصي'),
                    () => gpOpen(context, const EditProfileScreen()),
                    subtitle: context.tr('Name, phone', 'الاسم والهاتف')),
                _row(context, Icons.lock_outline, context.tr('Change password', 'تغيير كلمة المرور'),
                    () => gpOpen(context, const ChangePasswordScreen())),
                _row(context, Icons.shield_outlined, context.tr('Privacy & security', 'الخصوصية والأمان'),
                    () => gpOpen(context, const PrivacySecurityScreen()),
                    subtitle: context.tr('Location, photos, account deletion', 'الموقع والصور وحذف الحساب')),
              ]),
              const SizedBox(height: 22),
              JsKicker(context.tr('2 · SUPPORT & ABOUT', '2 · الدعم وحول التطبيق')),
              const SizedBox(height: 10),
              _section(context, [
                _row(context, Icons.help_outline, context.tr('Help & support', 'المساعدة والدعم'),
                    () => gpOpen(context, const HelpSupportScreen())),
                _row(context, Icons.rate_review_outlined, context.tr('Send feedback', 'أرسل ملاحظاتك'),
                    () => gpOpen(context, const SendFeedbackScreen())),
                _row(context, Icons.info_outline, context.tr('About JordanSide', 'عن JordanSide'),
                    () => gpOpen(context, const AboutScreen())),
                _row(context, Icons.description_outlined, context.tr('Terms & conditions', 'الشروط والأحكام'),
                    () => gpOpen(context, const TermsScreen())),
              ]),
              const SizedBox(height: 22),
              JsKicker(context.tr('3 · APPEARANCE & LANGUAGE', '3 · المظهر واللغة')),
              const SizedBox(height: 10),
              JsLabel(context.tr('Theme', 'المظهر'), role: JsText.labelL),
              const SizedBox(height: 8),
              SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: ThemeMode.light,
                    label: Text(context.tr('Light', 'فاتح')),
                    icon: const Icon(Icons.light_mode_outlined),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    label: Text(context.tr('Dark', 'داكن')),
                    icon: const Icon(Icons.dark_mode_outlined),
                  ),
                  ButtonSegment(
                    value: ThemeMode.system,
                    label: Text(context.tr('System', 'النظام')),
                    icon: const Icon(Icons.brightness_auto_outlined),
                  ),
                ],
                selected: {settings.themeMode},
                onSelectionChanged: (s) => settings.setThemeMode(s.first),
              ),
              const SizedBox(height: 14),
              JsLabel(context.tr('Language', 'اللغة'), role: JsText.labelL),
              const SizedBox(height: 8),
              _section(context, [
                for (final (lang, title, sub) in [
                  (AppLanguage.arabic, 'العربية', context.tr('Arabic · right-to-left', 'من اليمين إلى اليسار')),
                  (AppLanguage.english, 'English', context.tr('English · left-to-right', 'الإنجليزية · من اليسار إلى اليمين')),
                ])
                  ListTile(
                    leading: Icon(
                      settings.language == lang ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                      color: c.primary,
                    ),
                    title: Text(title, style: JsType.of(context, JsText.labelL)),
                    subtitle: Text(sub, style: JsType.of(context, JsText.bodyS, color: c.textSecondary)),
                    selected: settings.language == lang,
                    onTap: () => settings.setLanguage(lang),
                  ),
              ]),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: c.danger,
                  side: BorderSide(color: c.danger),
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: () => _logOut(context, demo: me.demo),
                icon: Icon(me.demo ? Icons.science_outlined : Icons.logout),
                label: Text(me.demo ? context.tr('Exit demo', 'إنهاء التجربة') : context.tr('Log out', 'تسجيل الخروج')),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  context.tr('JordanSide 1.0.0 · Made in Amman', 'JordanSide 1.0.0 · صُنع في عمّان'),
                  style: JsType.of(context, JsText.bodyS, color: c.textTertiary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Material, not a coloured Container: ListTiles need it to paint ink.
  Widget _section(BuildContext context, List<Widget> rows) => Material(
        color: context.js.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(JsRadius.xl),
          side: BorderSide(color: context.js.border),
        ),
        child: Column(children: rows),
      );

  Widget _row(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback onTap, {
    bool danger = false,
    bool chevron = false,
    String? subtitle,
  }) {
    final c = context.js;
    final color = danger ? c.danger : c.textPrimary;
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(label, style: JsType.of(context, JsText.labelL, color: color)),
      subtitle: subtitle == null
          ? null
          : Text(subtitle, style: JsType.of(context, JsText.bodyS, color: c.textSecondary)),
      trailing: danger && !chevron ? null : JsForwardIcon(color: c.textSecondary),
      onTap: onTap,
    );
  }
}
