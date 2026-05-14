import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/monitoring_models.dart';
import '../services/api_service.dart';
import 'dashboard_screen.dart';

/// Landing screen after splash.
/// Each category shows two donut rings (Error / Normal) + a split bar,
/// tappable to open the corresponding dashboard tab.
class OverviewScreen extends StatefulWidget {
  const OverviewScreen({super.key});

  @override
  State<OverviewScreen> createState() => _OverviewScreenState();
}

class _OverviewScreenState extends State<OverviewScreen>
    with SingleTickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  List<ApplicationData>? _appData;
  bool _isLoading = true;
  String? _error;
  DateTime? _lastSync;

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
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final data = await _apiService.fetchCurrentState();
      setState(() {
        _appData = data;
        _lastSync = DateTime.now();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  List<Feature> get _qcFeatures {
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
    final features = qc.isNotEmpty
        ? qc.first.features
        : (_appData!.isNotEmpty ? _appData!.first.features : <Feature>[]);
    return features
        .where((f) =>
            f.featureName.startsWith('User-Simulated') ||
            f.featureName.startsWith('Emulated'))
        .toList();
  }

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
        child: _isLoading && _appData == null
            ? _buildLoading()
            : _error != null && _appData == null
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
                style: const TextStyle(
                    color: Color(0xFF8B95A8), fontSize: 12),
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
          child: RefreshIndicator(
            onRefresh: _loadData,
            color: const Color(0xFF4CAF50),
            backgroundColor: const Color(0xFF151B2C),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              children: [
                _buildCategoryCard(
                  title: 'User Journey',
                  icon: Icons.group_rounded,
                  iconColor: const Color(0xFF5B5FE8),
                  features: _userSimulatedFeatures,
                  onTap: () => _openDashboard(0),
                ),
                const SizedBox(height: 16),
                _buildCategoryCard(
                  title: 'API',
                  icon: Icons.flag_rounded,
                  iconColor: const Color(0xFFFFA726),
                  features: _qcFeatures,
                  onTap: () => _openDashboard(1),
                ),
                const SizedBox(height: 16),
                _buildCategoryCard(
                  title: 'Data Flow',
                  icon: Icons.timeline_rounded,
                  iconColor: const Color(0xFF42A5F5),
                  features: _qcFeatures,
                  onTap: () => _openDashboard(2),
                ),
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    'Pull down to refresh',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.35),
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    final syncText = _lastSync == null
        ? '...'
        : _relativeTime(_lastSync!);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'QCWatch',
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 10),
          Row(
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
                            .withValues(alpha: _pulseAnimation.value * 0.6),
                        blurRadius: 6,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Live Monitoring Active',
                style: TextStyle(
                  color: Color(0xFF4CAF50),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                'Last sync: $syncText',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.5),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _relativeTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 5) return 'just now';
    if (diff.inSeconds < 60) return '${diff.inSeconds}s ago';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    return DateFormat('h:mm a').format(dt);
  }

  Widget _buildCategoryCard({
    required String title,
    required IconData icon,
    required Color iconColor,
    required List<Feature> features,
    required VoidCallback onTap,
  }) {
    final normalCount =
        features.where((f) => f.overallStatus == HealthStatus.healthy).length;
    final errorCount = features
        .where((f) =>
            f.overallStatus == HealthStatus.critical ||
            f.overallStatus == HealthStatus.warning)
        .length;
    final noDataCount =
        features.where((f) => f.overallStatus == HealthStatus.noData).length;
    final total = features.length;
    final actionableTotal = total - noDataCount; // for percentages
    final normalPct = actionableTotal == 0
        ? 0.0
        : (normalCount / actionableTotal) * 100;
    final errorPct = actionableTotal == 0
        ? 0.0
        : (errorCount / actionableTotal) * 100;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          decoration: BoxDecoration(
            color: const Color(0xFF0F1524),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row: icon + title + chevron
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: iconColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: iconColor, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white.withValues(alpha: 0.4),
                    size: 22,
                  ),
                ],
              ),
              const SizedBox(height: 22),
              // Dual rings
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _statRing(
                    count: errorCount,
                    total: actionableTotal == 0 ? 1 : actionableTotal,
                    color: const Color(0xFFE53935),
                    label: 'ERROR',
                  ),
                  _statRing(
                    count: normalCount,
                    total: actionableTotal == 0 ? 1 : actionableTotal,
                    color: const Color(0xFF4CAF50),
                    label: 'NORMAL',
                  ),
                ],
              ),
              const SizedBox(height: 20),
              // Split bar
              _splitBar(
                  normalCount: normalCount, errorCount: errorCount),
              const SizedBox(height: 10),
              // Percentage labels
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _legendDot(const Color(0xFF4CAF50)),
                  const SizedBox(width: 4),
                  Text(
                    '${normalPct.toStringAsFixed(1)}% Normal',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 14),
                  _legendDot(const Color(0xFFE53935)),
                  const SizedBox(width: 4),
                  Text(
                    '${errorPct.toStringAsFixed(1)}% Error',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statRing({
    required int count,
    required int total,
    required Color color,
    required String label,
  }) {
    final fraction = total == 0 ? 0.0 : count / total;
    return Column(
      children: [
        SizedBox(
          width: 96,
          height: 96,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Background ring
              SizedBox(
                width: 96,
                height: 96,
                child: CircularProgressIndicator(
                  value: 1.0,
                  strokeWidth: 8,
                  valueColor:
                      AlwaysStoppedAnimation<Color>(color.withValues(alpha: 0.12)),
                ),
              ),
              // Foreground ring
              SizedBox(
                width: 96,
                height: 96,
                child: CircularProgressIndicator(
                  value: fraction,
                  strokeWidth: 8,
                  strokeCap: StrokeCap.round,
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                  backgroundColor: Colors.transparent,
                ),
              ),
              // Count
              Text(
                '$count',
                style: TextStyle(
                  color: color,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.55),
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
          ),
        ),
      ],
    );
  }

  Widget _splitBar({required int normalCount, required int errorCount}) {
    final totalActionable = normalCount + errorCount;
    if (totalActionable == 0) {
      return Container(
        height: 6,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(3),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: SizedBox(
        height: 6,
        child: Row(
          children: [
            Expanded(
              flex: normalCount * 1000 + 1,
              child: Container(color: const Color(0xFF4CAF50)),
            ),
            Expanded(
              flex: errorCount * 1000 + 1,
              child: Container(color: const Color(0xFFE53935)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _legendDot(Color color) {
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }
}
