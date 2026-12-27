import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../data/mission_catalog.dart';
import '../mission_config.dart';
import '../models/discovery_point.dart';
import '../services/geo.dart';
import '../services/location_service.dart';
import '../services/mission_camera.dart';
import '../services/mission_visit_store.dart';
import '../widgets/mission_widgets.dart';
import 'mission_visit_screen.dart';
import 'photo_confirm_screen.dart';

enum _Stage { webUnsupported, checking, locationOff, locationDenied, locationBlocked, cameraDenied, cameraError, alreadyCollected, ready }

/// Figma D1–D6: live in-app camera for a discovery point.
///
/// * Photos come only from this camera; there is no gallery picker and no
///   gallery / storage permission.
/// * Location is read once to unlock the shutter and once more at the moment
///   of capture (the evidence). Nothing runs in the background.
class MissionCameraScreen extends StatefulWidget {
  const MissionCameraScreen({
    super.key,
    required this.pointId,
    this.config = MissionConfig.standard,
    this.cameraFactory,
    this.location,
  });

  final String pointId;
  final MissionConfig config;
  final MissionCameraFactory? cameraFactory;
  final LocationService? location;

  @override
  State<MissionCameraScreen> createState() => _MissionCameraScreenState();
}

class _MissionCameraScreenState extends State<MissionCameraScreen> with WidgetsBindingObserver {
  late final DiscoveryPoint _point = MissionCatalog.point(widget.pointId)!;
  late final LocationService _location = widget.location ?? GeolocatorLocationService.instance;
  late final LocationValidator _validator = LocationValidator(widget.config);
  final String _sessionId = const Uuid().v4();

  MissionCamera? _camera;
  _Stage _stage = kIsWeb ? _Stage.webUnsupported : _Stage.checking;
  LocationCheck? _check;
  bool _fixing = false;
  bool _capturing = false;
  bool _starting = false;
  String? _existingVisitId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_start());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_camera?.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Release the camera in the background; restart it when back.
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      final cam = _camera;
      _camera = null;
      unawaited(cam?.dispose());
      if (mounted && _stage == _Stage.ready) setState(() {});
    } else if (state == AppLifecycleState.resumed && mounted) {
      unawaited(_start());
    }
  }

  Future<void> _start() async {
    // Called from initState too, where setState() is not allowed; the
    // initial stage is already `checking`.
    // Mission photos are stored privately on the device's file system,
    // which a browser doesn't have: capture is mobile-only.
    if (kIsWeb) {
      if (_stage != _Stage.webUnsupported) setState(() => _stage = _Stage.webUnsupported);
      return;
    }
    if (_stage != _Stage.checking) setState(() => _stage = _Stage.checking);
    final store = MissionVisitStore.instance;
    await store.ensureLoaded();
    final live = store.liveVisitForPoint(_point.id);
    if (live != null) {
      _existingVisitId = live.visitId;
      return _go(_Stage.alreadyCollected);
    }
    final availability = await _location.availability();
    switch (availability) {
      case LocationAvailability.serviceDisabled:
        return _go(_Stage.locationOff);
      case LocationAvailability.denied:
        return _go(_Stage.locationDenied);
      case LocationAvailability.deniedForever:
        return _go(_Stage.locationBlocked);
      case LocationAvailability.ready:
        break;
    }
    await _startCamera();
  }

  Future<void> _startCamera() async {
    if (_camera?.isReady ?? false) {
      _go(_Stage.ready);
      unawaited(_precheck());
      return;
    }
    // The permission dialog pauses and resumes the app, which starts this again
    // while the first start still waits for the answer. That one goes on.
    if (_starting) return;
    _starting = true;
    final cam = (widget.cameraFactory ?? PluginMissionCamera.factory)();
    try {
      await cam.initialize();
      if (!mounted) {
        await cam.dispose();
        return;
      }
      _camera = cam;
      _go(_Stage.ready);
      unawaited(_precheck());
    } on CameraAccessDenied {
      await cam.dispose();
      _go(_Stage.cameraDenied);
    } catch (e) {
      debugPrint('Camera failed to start: $e');
      await cam.dispose();
      _go(_Stage.cameraError);
    } finally {
      _starting = false;
    }
  }

  void _go(_Stage s) {
    if (mounted) setState(() => _stage = s);
  }

  /// One location read to decide whether the shutter can unlock (D1 / D5).
  Future<void> _precheck() async {
    if (_fixing) return;
    setState(() => _fixing = true);
    try {
      final fix = await _location.currentFix();
      if (mounted) setState(() => _check = _validator.check(fix, _point));
    } on LocationUnavailable catch (e) {
      if (!mounted) return;
      if (e.availability == LocationAvailability.serviceDisabled) return _go(_Stage.locationOff);
      if (e.availability == LocationAvailability.denied) return _go(_Stage.locationDenied);
      if (e.availability == LocationAvailability.deniedForever) return _go(_Stage.locationBlocked);
      setState(() => _check = null);
      _snack(context.tr('No GPS fix yet. Step into open sky and try again.', 'لم يُحدَّد الموقع بعد. انتقل إلى مكان مكشوف وحاول مجدداً.'));
    } finally {
      if (mounted) setState(() => _fixing = false);
    }
  }

  Future<void> _requestLocation() async {
    final a = await _location.requestPermission();
    switch (a) {
      case LocationAvailability.ready:
        await _startCamera();
      case LocationAvailability.serviceDisabled:
        _go(_Stage.locationOff);
      case LocationAvailability.deniedForever:
        _go(_Stage.locationBlocked);
      case LocationAvailability.denied:
        _go(_Stage.locationDenied);
    }
  }

  void _snack(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _capture() async {
    final cam = _camera;
    if (cam == null || _capturing) return;
    setState(() => _capturing = true);
    String? path;
    try {
      // Photo and the evidence fix are taken together, at the shutter press.
      final results = await Future.wait<Object>([cam.takePicture(), _location.currentFix()]);
      path = results[0] as String;
      final fix = results[1] as LocationFix;
      final check = _validator.check(fix, _point);
      if (!mounted) return;
      setState(() => _check = check);
      if (check is! InRange) {
        await _discard(path);
        if (!mounted) return;
        _snack(switch (check) {
          TooFar() => context.tr('You moved out of the 150 m area. Nothing was saved.', 'خرجت من نطاق 150 م. لم يُحفظ شيء.'),
          WeakSignal() => context.tr('GPS became too weak. Nothing was saved.', 'ضعفت دقة الموقع. لم يُحفظ شيء.'),
          _ => context.tr('Location couldn’t be confirmed. Nothing was saved.', 'تعذّر تأكيد الموقع. لم يُحفظ شيء.'),
        });
        return;
      }
      final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => PhotoConfirmScreen(point: _point, photoPath: path!, fix: fix, captureSessionId: _sessionId, config: widget.config),
      ));
      if (saved != true) await _discard(path); // Retake: drop the photo.
    } on LocationUnavailable {
      if (path != null) await _discard(path);
      if (mounted) _snack(context.tr('Location couldn’t be read at capture. Nothing was saved.', 'تعذّرت قراءة الموقع عند الالتقاط. لم يُحفظ شيء.'));
    } on CameraStartFailed {
      if (mounted) _go(_Stage.cameraError);
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  Future<void> _discard(String path) async {
    try {
      final f = File(path);
      if (await f.exists()) await f.delete();
    } on FileSystemException {
      // Temporary file in the cache folder; the OS will clear it.
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final title = context.tr('Capture', 'الالتقاط');
    Widget panel(Widget child) => Scaffold(
          backgroundColor: c.canvas,
          appBar: JsTopBar(title: title),
          body: SafeArea(
            top: false,
            child: Column(children: [
              JsLabel(_point.name(context), role: JsText.bodyM, color: c.textSecondary),
              Expanded(child: child),
            ]),
          ),
        );
    switch (_stage) {
      case _Stage.webUnsupported:
        return panel(MissionStatePanel(
          icon: Icons.phone_iphone,
          title: context.tr('Capture on your phone', 'التقط من هاتفك'),
          body: context.tr(
            'Photo missions use your phone’s camera and keep the photo privately on the device. Open JordanSide on Android or iOS to capture this point.',
            'تستخدم مهام التصوير كاميرا هاتفك وتحفظ الصورة بخصوصية على الجهاز. افتح JordanSide على Android أو iOS لالتقاط هذه النقطة.',
          ),
          primaryLabel: context.tr('Back', 'رجوع'),
          onPrimary: () => Navigator.pop(context),
        ));
      case _Stage.checking:
        return panel(const Center(child: CircularProgressIndicator()));
      case _Stage.alreadyCollected:
        return panel(MissionStatePanel(
          icon: Icons.approval_outlined,
          title: context.tr('Already in your passport', 'موجود في جوازك'),
          body: context.tr('You already captured this point. One visit per point keeps your passport honest.',
              'سبق أن التقطت هذه النقطة. زيارة واحدة لكل نقطة تُبقي جوازك دقيقاً.'),
          primaryLabel: context.tr('View this visit', 'عرض هذه الزيارة'),
          onPrimary: () => Navigator.of(context).pushReplacement(
            MaterialPageRoute<void>(builder: (_) => MissionVisitScreen(visitId: _existingVisitId!)),
          ),
          secondaryLabel: context.tr('Back to the map', 'العودة إلى الخريطة'),
          onSecondary: () => Navigator.pop(context),
        ));
      case _Stage.cameraDenied: // D2
        return panel(MissionStatePanel(
          icon: Icons.no_photography_outlined,
          title: context.tr('Allow camera to capture', 'اسمح باستخدام الكاميرا للالتقاط'),
          body: context.tr(
            'JordanSide needs the camera to take a new photo at this point. We never open your gallery and never upload anything without your confirmation.',
            'يحتاج JordanSide إلى الكاميرا لالتقاط صورة جديدة عند هذه النقطة. لا نفتح معرض صورك أبداً ولا نرفع أي شيء دون تأكيدك.',
          ),
          primaryLabel: context.tr('Open settings', 'فتح الإعدادات'),
          onPrimary: () async {
            await _location.openAppSettings();
          },
          secondaryLabel: context.tr('Try again', 'حاول مجدداً'),
          onSecondary: _startCamera,
        ));
      case _Stage.locationDenied: // D3
        return panel(MissionStatePanel(
          icon: Icons.location_on_outlined,
          title: context.tr('Allow location for this capture', 'اسمح بالموقع لهذا الالتقاط'),
          body: context.tr(
            'Your location is checked once, when you take the photo, to confirm you are at the ${_point.nameEn}. It is never tracked in the background.',
            'يُتحقَّق من موقعك مرة واحدة عند التقاط الصورة لتأكيد وجودك في ${_point.nameAr}. لا يُتتبَّع موقعك في الخلفية أبداً.',
          ),
          primaryLabel: context.tr('Allow while using the app', 'السماح أثناء استخدام التطبيق'),
          onPrimary: _requestLocation,
          secondaryLabel: context.tr('Not now', 'ليس الآن'),
          onSecondary: () => Navigator.pop(context),
        ));
      case _Stage.locationBlocked: // D3, permission permanently denied
        return panel(MissionStatePanel(
          icon: Icons.location_off_outlined,
          title: context.tr('Allow location for this capture', 'اسمح بالموقع لهذا الالتقاط'),
          body: context.tr(
            'Location is turned off for JordanSide. Allow it “while using the app” in settings — it is read once, at capture, and never in the background.',
            'الموقع متوقف لتطبيق JordanSide. اسمح به «أثناء استخدام التطبيق» من الإعدادات — يُقرأ مرة واحدة عند الالتقاط ولا يُستخدم في الخلفية.',
          ),
          primaryLabel: context.tr('Open settings', 'فتح الإعدادات'),
          onPrimary: () async {
            await _location.openAppSettings();
          },
          secondaryLabel: context.tr('Try again', 'حاول مجدداً'),
          onSecondary: _start,
        ));
      case _Stage.locationOff: // D4
        return panel(MissionStatePanel(
          icon: Icons.location_disabled_outlined,
          title: context.tr('Location services are off', 'خدمات الموقع متوقفة'),
          body: context.tr(
            'Turn on location services in your phone settings to capture at a discovery point. Your downloaded map still works without them.',
            'شغّل خدمات الموقع من إعدادات هاتفك للالتقاط عند نقطة استكشاف. خريطتك المنزّلة تعمل من دونها.',
          ),
          primaryLabel: context.tr('Open location settings', 'فتح إعدادات الموقع'),
          onPrimary: () async {
            await _location.openLocationSettings();
          },
          secondaryLabel: context.tr('Back to the map', 'العودة إلى الخريطة'),
          onSecondary: () => Navigator.pop(context),
        ));
      case _Stage.cameraError: // D6
        return panel(MissionStatePanel(
          icon: Icons.videocam_off_outlined,
          danger: true,
          title: context.tr('The camera can’t start', 'تعذّر تشغيل الكاميرا'),
          body: context.tr(
            'Another app may be using it, or the camera hit an error. Close other camera apps and try again. Nothing was saved or lost.',
            'ربما يستخدمها تطبيق آخر، أو حدث خطأ في الكاميرا. أغلق تطبيقات الكاميرا الأخرى وحاول مجدداً. لم يُحفظ أو يُفقد أي شيء.',
          ),
          primaryLabel: context.tr('Try again', 'حاول مجدداً'),
          onPrimary: _startCamera,
          secondaryLabel: context.tr('Back to the point', 'العودة إلى النقطة'),
          onSecondary: () => Navigator.pop(context),
        ));
      case _Stage.ready:
        return _cameraView(context);
    }
  }

  Widget _cameraView(BuildContext context) {
    final check = _check;
    final maxAcc = widget.config.maxAccuracyMeters.round();
    final ready = check is InRange && !_capturing && (_camera?.isReady ?? false);
    final weak = check is WeakSignal || check is StaleFix;
    final far = check is TooFar;
    final dist = check == null ? null : formatDistance(check.distanceMeters, arabic: context.isRtl);

    Widget chip(IconData icon, String text, {Color? color}) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(JsRadius.pill)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 14, color: color ?? Colors.white),
            const SizedBox(width: 5),
            Flexible(child: Text(text, style: JsType.of(context, JsText.labelM, color: color ?? Colors.white).copyWith(fontSize: 12))),
          ]),
        );

    final rangeChip = check == null
        ? chip(Icons.gps_not_fixed, _fixing ? context.tr('Checking location…', 'جارٍ تحديد الموقع…') : context.tr('Location not checked', 'لم يُحدَّد الموقع'))
        : far
            ? chip(Icons.near_me_disabled_outlined, context.tr('Too far · $dist', 'بعيد · $dist'), color: const Color(0xFFFFB4A8))
            : chip(Icons.place, context.tr('In range · $dist', 'ضمن النطاق · $dist'), color: const Color(0xFFB8E0C2));
    final gpsChip = check == null
        ? null
        : weak
            ? chip(Icons.gps_off, context.tr('GPS ±${check.accuracyMeters.round()} m · too weak', 'الموقع ±${check.accuracyMeters.round()} م · ضعيف'),
                color: const Color(0xFFFFD58A))
            : chip(Icons.gps_fixed, context.tr('GPS ±${check.accuracyMeters.round()} m', 'الموقع ±${check.accuracyMeters.round()} م'));

    return Scaffold(
      backgroundColor: JsColors.basalt,
      body: Stack(fit: StackFit.expand, children: [
        if (_camera != null) _camera!.preview(),
        if (weak) ColoredBox(color: Colors.black.withValues(alpha: 0.35)),
        // Viewfinder corners.
        const Center(child: FractionallySizedBox(widthFactor: 0.8, heightFactor: 0.5, child: CustomPaint(painter: _CornersPainter()))),
        SafeArea(
          // Scrolls when the phone is on its side or the text is large.
          child: CustomScrollView(slivers: [SliverFillRemaining(hasScrollBody: false, child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
              child: Row(children: [
                IconButton(
                  tooltip: context.tr('Close', 'إغلاق'),
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
                Expanded(
                  child: Column(children: [
                    JsLabel(_point.name(context), role: JsText.title, color: Colors.white),
                    JsLabel('${_point.type.label(context)} · ${MissionCatalog.region(_point.regionId)?.name(context) ?? ''}',
                        role: JsText.bodyS, color: Colors.white70),
                  ]),
                ),
                IconButton(
                  tooltip: context.tr('Check location again', 'أعد تحديد الموقع'),
                  onPressed: _fixing ? null : _precheck,
                  icon: Icon(_fixing ? Icons.more_horiz : Icons.my_location, color: Colors.white),
                ),
              ]),
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 6, alignment: WrapAlignment.center, children: [rangeChip, ?gpsChip]),
            const Spacer(),
            if (weak && check != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(children: [
                  const Icon(Icons.satellite_alt_outlined, color: Colors.white, size: 32),
                  const SizedBox(height: 8),
                  JsLabel(
                    context.tr('Waiting for a better GPS fix — step into open sky, away from the canyon walls',
                        'بانتظار تحديد أدق للموقع — انتقل إلى مكان مكشوف بعيداً عن جدران الوادي'),
                    role: JsText.bodyM,
                    color: Colors.white,
                    align: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  JsLabel(context.tr('Capture unlocks at ±$maxAcc m or better', 'يُتاح الالتقاط عند دقة ±$maxAcc م أو أفضل'),
                      role: JsText.bodyS, color: Colors.white70),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white54)),
                    onPressed: _fixing ? null : _precheck,
                    child: Text(context.tr('Check again', 'تحقّق مجدداً')),
                  ),
                ]),
              )
            else if (far)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: JsLabel(
                  context.tr('Get within ${widget.config.visitRadiusMeters.round()} m of the point to capture.',
                      'اقترب إلى ${widget.config.visitRadiusMeters.round()} م من النقطة لتتمكن من الالتقاط.'),
                  role: JsText.bodyM,
                  color: Colors.white,
                  align: TextAlign.center,
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(JsRadius.md)),
                  child: JsLabel(_point.prompt(context), role: JsText.bodyM, color: Colors.white, align: TextAlign.center),
                ),
              ),
            const SizedBox(height: 20),
            _Shutter(enabled: ready, busy: _capturing, onTap: _capture),
            const SizedBox(height: 12),
            JsLabel(context.tr('New photos only · saved privately to your trip', 'صور جديدة فقط · تُحفظ بخصوصية في رحلتك'),
                role: JsText.bodyS, color: Colors.white70, align: TextAlign.center),
            const SizedBox(height: 16),
          ]))]),
        ),
      ]),
    );
  }
}

/// Figma "Camera/Shutter" (Ready / Disabled).
class _Shutter extends StatelessWidget {
  const _Shutter({required this.enabled, required this.busy, required this.onTap});
  final bool enabled, busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        enabled: enabled,
        label: context.tr('Take photo', 'التقاط الصورة'),
        child: GestureDetector(
          onTap: enabled ? onTap : null,
          child: Container(
            width: 76,
            height: 76,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white.withValues(alpha: enabled ? 1 : 0.4), width: 4)),
            child: Container(
              decoration: BoxDecoration(shape: BoxShape.circle, color: enabled ? JsColors.brass : Colors.white24),
              child: busy ? const Padding(padding: EdgeInsets.all(18), child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)) : null,
            ),
          ),
        ),
      );
}

class _CornersPainter extends CustomPainter {
  const _CornersPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const l = 28.0;
    final w = size.width, h = size.height;
    for (final (x, y, dx, dy) in [(0.0, 0.0, 1.0, 1.0), (w, 0.0, -1.0, 1.0), (0.0, h, 1.0, -1.0), (w, h, -1.0, -1.0)]) {
      canvas.drawLine(Offset(x, y), Offset(x + dx * l, y), p);
      canvas.drawLine(Offset(x, y), Offset(x, y + dy * l), p);
    }
  }

  @override
  bool shouldRepaint(_CornersPainter oldDelegate) => false;
}
