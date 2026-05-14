import 'dart:async';
import 'package:flutter/material.dart';
import '../models/monitoring_models.dart';
import '../services/api_service.dart';
import '../services/red_alert_notifier.dart';
import 'dashboard_screen.dart';

/// First landing screen after splash. Shows a compact dot-grid for each
/// category. Tapping a card opens the corresponding [DashboardScreen] tab.
class DotOverviewScreen extends StatefulWidget {
  const DotOverviewScreen({super.key});

  @override
  State<DotOverviewScreen> createState() => _DotOverviewScreenState();
}

class _DotOverviewScreenState extends State<DotOverviewScreen>
    with SingleTickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  List<ApplicationData>? _appData;
  bool _isLoading = true;
  String? _error;
  Timer? _pollTimer;
  static const Duration _pollInterval = Duration(seconds: 30);

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnimation =
        Tween<double>(begin: 0.4, end: 1.0).animate(_pulseController);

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
    _pulseController.dispose();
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

  /// All QC features, unfiltered. Used as the source of truth for red-alert
  /// notifications so journey, API, data-flow, log-based and HL7 inbound
  /// features all contribute to the badge count.
  List<Feature> get _allQcFeatures {
    if (_appData == null) return [];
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

  List<Feature> get _userSimulatedFeatures => _qcFeatures
      .where((f) => f.featureName.startsWith('User-Simulated'))
      .toList();

  void _openDashboard(int tabIndex) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DashboardScreen(initialTabIndex: tabIndex),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0F1C),
      body: SafeArea(
        child: _isLoading
            ? _buildLoading()
            : _error != null
                ? _buildError()
                : _buildContent(),
      ),
    );
  }

  Widget _buildLoading() {
    return const Center(
      child: SizedBox(
        width: 40,
        height: 40,
        child: CircularProgressIndicator(
          strokeWidth: 3,
          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF42A5F5)),
        ),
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
            const Icon(Icons.cloud_off_rounded,
                size: 40, color: Color(0xFFE53935)),
            const SizedBox(height: 16),
            const Text('Unable to connect',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text(_error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF8B95A8), fontSize: 12),
                maxLines: 3,
                overflow: TextOverflow.ellipsis),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _loadData,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1A3A6B),
                foregroundColor: Colors.white,
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    return Column(
      children: [
        _buildHeader(),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            children: [
              _buildCategoryCard(
                title: 'User Journey',
                subtitle: 'End-to-end flows',
                icon: Icons.route_rounded,
                gradient: const [Color(0xFF6366F1), Color(0xFF4F46E5)],
                features: _userSimulatedFeatures,
                onTap: () => _openDashboard(0),
              ),
              const SizedBox(height: 16),
              _buildCategoryCard(
                title: 'API',
                subtitle: 'REST endpoints',
                icon: Icons.hub_rounded,
                gradient: const [Color(0xFF0EA5E9), Color(0xFF0284C7)],
                features: _qcFeatures,
                onTap: () => _openDashboard(1),
              ),
              const SizedBox(height: 16),
              _buildCategoryCard(
                title: 'Data Flow',
                subtitle: 'Pipeline health',
                icon: Icons.timeline_rounded,
                gradient: const [Color(0xFF14B8A6), Color(0xFF0D9488)],
                features: _qcFeatures,
                onTap: () => _openDashboard(2),
              ),
            ],
          ),
        ),
        _buildFooter(),
      ],
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
      child: Row(
        children: [
          const Text(
            'QCWatch',
            style: TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          const Spacer(),
          _buildLiveBadge(),
        ],
      ),
    );
  }

  Widget _buildLiveBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF4CAF50).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: const Color(0xFF4CAF50).withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, _) => Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF4CAF50)
                    .withValues(alpha: _pulseAnimation.value),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF4CAF50)
                        .withValues(alpha: _pulseAnimation.value * 0.5),
                    blurRadius: 6,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          const Text(
            'Live',
            style: TextStyle(
              color: Color(0xFF4CAF50),
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Color> gradient,
    required List<Feature> features,
    required VoidCallback onTap,
  }) {
    final total = features.length;
    final working =
        features.where((f) => f.overallStatus == HealthStatus.healthy).length;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
          decoration: BoxDecoration(
            color: const Color(0xFF121829),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.04)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: gradient,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: gradient.first.withValues(alpha: 0.25),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Icon(icon, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            color: Color(0xFF8B95A8),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '$working/$total',
                    style: const TextStyle(
                      color: Color(0xFF8B95A8),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildDotGrid(features),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDotGrid(List<Feature> features) {
    if (features.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'No data available',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.4),
            fontSize: 12,
          ),
        ),
      );
    }

    const perRow = 20;
    final dots = features.take(perRow * 2).toList();
    final row1 = dots.take(perRow).toList();
    final row2 = dots.skip(perRow).toList();

    return Column(
      children: [
        _dotRow(row1, perRow),
        if (row2.isNotEmpty) ...[
          const SizedBox(height: 8),
          _dotRow(row2, perRow),
        ],
      ],
    );
  }

  Widget _dotRow(List<Feature> features, int slots) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(slots, (i) {
        if (i >= features.length) {
          return const SizedBox(width: 10, height: 10);
        }
        return _statusDot(features[i].overallStatus);
      }),
    );
  }

  Widget _statusDot(HealthStatus status) {
    final Color color;
    final double glow;
    final bool blink;
    switch (status) {
      case HealthStatus.healthy:
        color = const Color(0xFF4CAF50);
        glow = 0.4;
        blink = false;
        break;
      case HealthStatus.warning:
      case HealthStatus.critical:
        color = const Color(0xFFEF4444);
        glow = 0.45;
        blink = true;
        break;
      case HealthStatus.noData:
        color = const Color(0xFF2A3045);
        glow = 0.0;
        blink = false;
        break;
    }

    if (!blink) {
      return Container(
        width: 9,
        height: 9,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          boxShadow: glow > 0
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: glow),
                    blurRadius: 5,
                    spreadRadius: 0.3,
                  ),
                ]
              : null,
        ),
      );
    }

    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, _) {
        final t = _pulseAnimation.value;
        return Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: 0.3 + 0.7 * t),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: glow * t),
                blurRadius: 6 + 4 * t,
                spreadRadius: 0.3 + 0.7 * t,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFooter() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
      child: Row(
        children: [
          _legendItem(const Color(0xFFE53935), 'Error'),
          const SizedBox(width: 16),
          _legendItem(const Color(0xFF4CAF50), 'Normal'),
          const Spacer(),
          Text(
            'Tap to view details',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.4),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
