import 'dart:async';
import 'package:flutter/material.dart';
import '../models/monitoring_models.dart';
import '../services/api_service.dart';
import '../services/red_alert_notifier.dart';
import '../widgets/journey_card.dart';
import '../widgets/feature_card.dart';
import 'journey_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  final int initialTabIndex;

  const DashboardScreen({super.key, this.initialTabIndex = 0});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final ApiService _apiService = ApiService();
  List<ApplicationData>? _appData;
  bool _isLoading = true;
  String? _error;
  late int _sectionIndex;
  Timer? _pollTimer;
  static const Duration _pollInterval = Duration(seconds: 30);

  @override
  void initState() {
    super.initState();
    _sectionIndex = widget.initialTabIndex.clamp(0, 2);
    _apiService.setAuthToken(
      'JaYSOvP7CedK1NfQnzH7BtOjvWfeW2G0mC/mB7+hkP5UQlTdu+E3hfkca2YlgRzyo0PfGEflLXS/ecQuaQZ8g67D2/aQ1xNI/OjSN7pMyrEpnswdxxFZ0QMuxFO8Y6LKx2bS0k4l/pX7U4uMmhVH++UZYYylV58gWpgKmVWkkN530WIqT1LCI6sNlQ+q9QOP0cFlzH416u00m+1hr2J5ZLOy8RcJuTSWmTSlzBsPFx8=',
    );
    _loadData();
    _pollTimer = Timer.periodic(
      _pollInterval,
      (_) => _loadData(silent: true),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadData({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      final data = await _apiService.fetchCurrentState();
      if (!mounted) return;
      setState(() {
        _appData = data;
        _isLoading = false;
        _error = null;
      });
      RedAlertNotifier.instance.checkAndNotify(
        context,
        _qcFeatures,
        badgeCount: RedAlertNotifier.tabRedCount(_qcFeatures),
      );
    } catch (e) {
      if (!mounted) return;
      if (!silent) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  List<Feature> get _allQcFeatures {
    if (_appData == null) return [];
    // Accept any application whose short name or name mentions QC / QuikCharge.
    // Fall back to all features so that unexpected app-name formats still surface.
    final qc = _appData!.where((a) {
      final shortName = a.applicationShortName.toLowerCase();
      final fullName = a.applicationName.toLowerCase();
      return shortName == 'qc' ||
          shortName.contains('quikcharge') ||
          shortName.contains('quickcharge') ||
          fullName.contains('quikcharge') ||
          fullName.contains('quickcharge');
    });
    if (qc.isNotEmpty) return qc.first.features;
    if (_appData!.isNotEmpty) return _appData!.first.features;
    return [];
  }

  List<Feature> get _qcFeatures => _allQcFeatures
      .where((f) =>
          f.featureName.startsWith('User-Simulated') ||
          f.featureName.startsWith('Emulated'))
      .toList();

  List<Feature> get _userSimulatedFeatures => _allQcFeatures
      .where((f) => f.featureName.startsWith('User-Simulated'))
      .toList();

  List<Feature> get _apiFeatures => _qcFeatures;

  JourneyDefinition _journeyFromFeature(Feature f) {
    return JourneyDefinition(
      name: f.displayName,
      description: f.monitoringType,
      icon: Icons.touch_app_rounded,
      steps: [JourneyStep(name: f.displayName, featureId: f.featureId)],
    );
  }


  static const _sectionTitles = ['User Journeys', 'APIs', 'Data Flow'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0F1C),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D1B3E),
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: _headerIconButton(
            Icons.arrow_back_ios_new_rounded,
            () => Navigator.of(context).pop(),
          ),
        ),
        leadingWidth: 56,
        title: Text(
          _sectionTitles[_sectionIndex],
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: _headerIconButton(Icons.refresh_rounded, _loadData),
          ),
        ],
      ),
      body: _isLoading
          ? _buildLoading()
          : _error != null
              ? _buildError()
              : _buildSection(),
    );
  }

  Widget _buildSection() {
    switch (_sectionIndex) {
      case 0:
        return _buildJourneysTab();
      case 1:
      case 2:
      default:
        return _buildApisTab();
    }
  }

  Widget _headerIconButton(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border:
                Border.all(color: Colors.white.withValues(alpha: 0.15)),
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 48,
            height: 48,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF42A5F5)),
            ),
          ),
          const SizedBox(height: 20),
          const Text('Checking current status...',
              style: TextStyle(
                  color: Color(0xFF8B95A8),
                  fontSize: 14,
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFE53935).withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.cloud_off_rounded,
                  size: 40, color: Color(0xFFE53935)),
            ),
            const SizedBox(height: 20),
            const Text('Unable to connect',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.white)),
            const SizedBox(height: 8),
            Text(_error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Color(0xFF8B95A8), fontSize: 12),
                maxLines: 3,
                overflow: TextOverflow.ellipsis),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadData,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1A3A6B),
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.refresh_rounded, size: 18),
                  SizedBox(width: 8),
                  Text('Try Again',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Summary strip ──

  Widget _buildSummaryStrip(List<HealthStatus> statuses) {
    final green = statuses.where((s) => s == HealthStatus.healthy).length;
    final red = statuses
        .where((s) => s == HealthStatus.critical || s == HealthStatus.warning)
        .length;
    final gray = statuses.where((s) => s == HealthStatus.noData).length;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF121829),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.04)),
      ),
      child: Row(
        children: [
          _summaryTile('$green', 'Working', const Color(0xFF4CAF50)),
          _summaryTile('$red', 'Down', const Color(0xFFE53935)),
          _summaryTile('$gray', 'No Data', const Color(0xFF8B95A8)),
        ],
      ),
    );
  }

  Widget _summaryTile(String value, String label, Color color) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value,
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: color,
                  letterSpacing: -0.5)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF8B95A8),
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  // ── Tab 1: User Journeys ──

  Widget _buildJourneysTab() {
    final journeys = _userSimulatedFeatures.map(_journeyFromFeature).toList()
      ..sort((a, b) => _statusOrder(a.overallStatus(_qcFeatures))
          .compareTo(_statusOrder(b.overallStatus(_qcFeatures))));

    if (journeys.isEmpty) return _emptyState('No user journeys available');

    final statuses =
        journeys.map((j) => j.overallStatus(_qcFeatures)).toList();

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        _buildSummaryStrip(statuses),
        const SizedBox(height: 4),
        ...journeys.map((journey) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: JourneyCard(
                journey: journey,
                allFeatures: _qcFeatures,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => JourneyDetailScreen(
                      journey: journey,
                      allFeatures: _qcFeatures,
                    ),
                  ),
                ),
              ),
            )),
      ],
    );
  }

  // ── Tab 2: APIs ──

  Widget _buildApisTab() {
    final features = [..._apiFeatures]
      ..sort((a, b) => _statusOrder(a.overallStatus)
          .compareTo(_statusOrder(b.overallStatus)));
    if (features.isEmpty) return _emptyState('No API checks available');

    final statuses = features.map((f) => f.overallStatus).toList();

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        _buildSummaryStrip(statuses),
        const SizedBox(height: 4),
        ...features.map((f) => FeatureCard(
              feature: f,
              accentColor: const Color(0xFF1565C0),
            )),
      ],
    );
  }

  /// Lower value sorts first: down/failing states before healthy.
  int _statusOrder(HealthStatus s) {
    switch (s) {
      case HealthStatus.critical:
        return 0;
      case HealthStatus.warning:
        return 1;
      case HealthStatus.healthy:
        return 2;
      case HealthStatus.noData:
        return 3;
    }
  }


  Widget _emptyState(String message) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.inbox_rounded,
              size: 48, color: Colors.white.withValues(alpha: 0.15)),
          const SizedBox(height: 12),
          Text(message,
              style: const TextStyle(
                  color: Color(0xFF8B95A8), fontSize: 14)),
        ],
      ),
    );
  }
}
