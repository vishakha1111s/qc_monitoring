import 'package:app_badge_plus/app_badge_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/monitoring_models.dart';

/// Tracks current red features across refreshes and surfaces:
///   1. an in-app SnackBar for healthy → red transitions, and
///   2. a system notification + launcher-icon badge reflecting the current
///      red count (so the user sees a count without opening the app).
///
/// Foreground-only: the badge updates while the app's polling timer is alive.
/// On stock Android launchers the icon shows a notification dot rather than a
/// numeric count; iOS and badge-supporting Android launchers (Samsung etc.)
/// show the count.
class RedAlertNotifier {
  RedAlertNotifier._();
  static final RedAlertNotifier instance = RedAlertNotifier._();

  static const int _notificationId = 1001;
  static const String _channelId = 'qc_red_alerts';
  static const String _channelName = 'Red Alerts';
  static const String _channelDescription =
      'Notifications when QuikCharge features are down.';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  Set<int> _previousRedIds = <int>{};
  bool _initialized = false;
  bool _pluginReady = false;

  /// Initialize the local-notifications plugin and request permission.
  /// Safe to call multiple times.
  Future<void> init() async {
    if (_pluginReady) return;
    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      ),
    );
    await _plugin.initialize(initSettings);

    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    await _plugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);

    _pluginReady = true;
  }

  List<Feature> _detectNewRed(List<Feature> features) {
    final currentRed = features
        .where((f) => f.overallStatus == HealthStatus.critical)
        .toList();
    final currentRedIds = currentRed.map((f) => f.featureId).toSet();

    if (!_initialized) {
      _initialized = true;
      _previousRedIds = currentRedIds;
      return const [];
    }

    final newlyRed = currentRed
        .where((f) => !_previousRedIds.contains(f.featureId))
        .toList();
    _previousRedIds = currentRedIds;
    return newlyRed;
  }

  /// Computes the per-tab red count to use as the badge number:
  /// `journey red + api red + data-flow red`. Tabs may share underlying
  /// features, so this is intentionally additive (matches what the user sees
  /// when scanning each tab).
  static int tabRedCount(List<Feature> qcFeatures) {
    final apiRed = qcFeatures
        .where((f) => f.overallStatus == HealthStatus.critical)
        .length;
    // Data Flow tab currently renders the same feature list as APIs. If/when
    // the third tab is rewired to a true DataFlowTab, swap this for a count
    // of red flow nodes.
    final dataFlowRed = apiRed;
    final journeyRed = qcFeatures
        .where((f) =>
            f.featureName.startsWith('User-Simulated') &&
            f.overallStatus == HealthStatus.critical)
        .length;
    return journeyRed + apiRed + dataFlowRed;
  }

  /// Detects new red alerts in [features], shows an in-app SnackBar for them,
  /// and refreshes the system notification + badge.
  ///
  /// [badgeCount], when provided, overrides the icon-badge number. Pass
  /// [tabRedCount] when you want the badge to reflect the per-tab sum
  /// rather than unique red features.
  Future<void> checkAndNotify(
    BuildContext context,
    List<Feature> features, {
    int? badgeCount,
  }) async {
    final uniqueRedCount = features
        .where((f) => f.overallStatus == HealthStatus.critical)
        .length;
    final displayCount = badgeCount ?? uniqueRedCount;
    final newlyRed = _detectNewRed(features);

    if (newlyRed.isNotEmpty) {
      _showSnackBar(context, newlyRed);
    }
    await _refreshSystemNotification(displayCount, features);
  }

  void _showSnackBar(BuildContext context, List<Feature> newlyRed) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    final title = newlyRed.length == 1
        ? '${newlyRed.first.displayName} is down'
        : '${newlyRed.length} features went down';
    final detail = newlyRed.length == 1
        ? newlyRed.first.monitoringType
        : newlyRed.map((f) => f.displayName).join(' • ');

    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_rounded, color: Colors.white, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFFE53935),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 6),
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        action: SnackBarAction(
          label: 'Dismiss',
          textColor: Colors.white,
          onPressed: () => messenger.hideCurrentSnackBar(),
        ),
      ),
    );
  }

  /// Posts (or replaces) a single notification whose number reflects the
  /// current red-feature count and updates the launcher icon badge directly.
  /// Cancels both when the count is 0 so the badge clears.
  Future<void> _refreshSystemNotification(
    int redCount,
    List<Feature> features,
  ) async {
    // Always set the launcher badge — independent of the local-notifications
    // plugin's iOS quirks. app_badge_plus calls
    // UNUserNotificationCenter.setBadgeCount on iOS 16+ and falls back to
    // applicationIconBadgeNumber on older versions.
    try {
      if (await AppBadgePlus.isSupported()) {
        await AppBadgePlus.updateBadge(redCount);
      }
    } catch (_) {
      // Badge update is best-effort; never fail the refresh on it.
    }

    if (!_pluginReady) {
      // Plugin init in progress / failed; badge above still updates.
      return;
    }

    if (redCount == 0) {
      await _plugin.cancel(_notificationId);
      return;
    }

    final redFeatures = features
        .where((f) => f.overallStatus == HealthStatus.critical)
        .toList();
    final title = redCount == 1
        ? '1 red alert across QuikCharge tabs'
        : '$redCount red alerts across QuikCharge tabs';
    final body = redFeatures.isEmpty
        ? 'See QCWatch for details'
        : redFeatures.map((f) => f.displayName).join(', ');

    final androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      number: redCount,
      ongoing: true,
      onlyAlertOnce: true,
      ticker: title,
      styleInformation: BigTextStyleInformation(body),
    );
    final iosDetails = DarwinNotificationDetails(
      badgeNumber: redCount,
      presentAlert: true,
      presentBadge: true,
      presentSound: false,
    );

    await _plugin.show(
      _notificationId,
      title,
      body,
      NotificationDetails(android: androidDetails, iOS: iosDetails),
    );
  }
}
