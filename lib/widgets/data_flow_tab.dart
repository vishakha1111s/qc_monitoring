import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/monitoring_models.dart';

/// Displays the **current** data-flow state across the QC pipeline.
/// Each node shows its live status and when it was last checked.
class DataFlowTab extends StatefulWidget {
  final List<Feature> features;

  const DataFlowTab({super.key, required this.features});

  @override
  State<DataFlowTab> createState() => _DataFlowTabState();
}

class _DataFlowTabState extends State<DataFlowTab>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _pulseAnimation =
        Tween<double>(begin: 0.4, end: 1.0).animate(_pulseController);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  // ── Resolve feature(s) → node(s). Returns one node per matching feature
  //    so Emulated AND User-Simulated variants both appear.
  List<_FlowNode> _resolve(String nameFragment, IconData icon) {
    final matches = widget.features
        .where((f) =>
            f.featureName.contains(nameFragment) ||
            f.displayName.contains(nameFragment))
        .toList();
    if (matches.isEmpty) {
      return [
        _FlowNode(
            name: nameFragment, icon: icon, status: HealthStatus.noData),
      ];
    }
    return matches
        .map((f) => _FlowNode(
              name: f.displayName,
              icon: icon,
              status: f.overallStatus,
              lastChecked: f.lastCheckTime,
              testType: f.monitoringType,
            ))
        .toList();
  }

  // ── Layer definitions ──

  List<_FlowNode> get _clientNodes => [
        ..._resolve('Add Patient', Icons.person_add_rounded),
      ];

  List<_FlowNode> get _apiNodes => [
        ..._resolve('Get Hospitals', Icons.local_hospital_rounded),
        ..._resolve('Get Patients', Icons.people_rounded),
        ..._resolve('Encounters', Icons.folder_shared_rounded),
        ..._resolve('Encounter Search', Icons.search_rounded),
      ];

  List<_FlowNode> get _backendNodes => [
        ..._resolve('Get Cpts', Icons.medical_information_rounded),
        ..._resolve('Get Icds', Icons.code_rounded),
        ..._resolve('Charges Save', Icons.save_rounded),
        ..._resolve('Charges Delete', Icons.delete_outline_rounded),
        ..._resolve('Update Charge Assignment', Icons.assignment_rounded),
      ];

  @override
  Widget build(BuildContext context) {
    final layers = [
      _FlowLayer(
        title: 'CLIENT',
        subtitle: 'Mobile / Browser',
        icon: Icons.phone_android_rounded,
        color: const Color(0xFF5C6BC0),
        nodes: _clientNodes,
      ),
      _FlowLayer(
        title: 'API GATEWAY',
        subtitle: 'REST endpoints',
        icon: Icons.api_rounded,
        color: const Color(0xFF1565C0),
        nodes: _apiNodes,
      ),
      _FlowLayer(
        title: 'BACKEND SERVICES',
        subtitle: 'Processing & persistence',
        icon: Icons.dns_rounded,
        color: const Color(0xFF00897B),
        nodes: _backendNodes,
      ),
    ];

    return ListView(
      padding: const EdgeInsets.only(bottom: 40),
      children: [
        _buildLiveHeader(layers),
        const SizedBox(height: 8),
        ...layers.asMap().entries.map((entry) {
          final idx = entry.key;
          final layer = entry.value;
          final isLast = idx == layers.length - 1;
          // Arrow color: green if both adjacent layers are fully healthy
          final nextLayer = isLast ? null : layers[idx + 1];
          return Column(
            children: [
              _buildLayerCard(layer),
              if (!isLast) _buildFlowArrow(layer, nextLayer!),
            ],
          );
        }),
      ],
    );
  }

  // ── Live header with pulse ──

  Widget _buildLiveHeader(List<_FlowLayer> layers) {
    final allNodes = layers.expand((l) => l.nodes).toList();
    final total = allNodes.length;
    final healthy =
        allNodes.where((n) => n.status == HealthStatus.healthy).length;
    final issues = allNodes
        .where((n) =>
            n.status == HealthStatus.critical ||
            n.status == HealthStatus.warning)
        .length;

    final Color bannerColor;
    final String bannerText;
    final IconData bannerIcon;
    if (issues > 0) {
      bannerColor = const Color(0xFFE53935);
      bannerText = '$issues node${issues > 1 ? 's' : ''} blocked right now';
      bannerIcon = Icons.warning_rounded;
    } else if (healthy == total) {
      bannerColor = const Color(0xFF4CAF50);
      bannerText = 'All pipelines flowing';
      bannerIcon = Icons.check_circle_rounded;
    } else {
      bannerColor = const Color(0xFF8B95A8);
      bannerText = 'Waiting for live data';
      bannerIcon = Icons.hourglass_empty_rounded;
    }

    final now = DateFormat('h:mm a').format(DateTime.now());

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: bannerColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: bannerColor.withValues(alpha: 0.15)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Pulsing live dot
              AnimatedBuilder(
                animation: _pulseAnimation,
                builder: (context, child) => Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: bannerColor.withValues(alpha: _pulseAnimation.value),
                    boxShadow: [
                      BoxShadow(
                        color: bannerColor
                            .withValues(alpha: _pulseAnimation.value * 0.5),
                        blurRadius: 6,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'LIVE',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: bannerColor,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'as of $now',
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF8B95A8),
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$healthy / $total OK',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(bannerIcon, color: bannerColor, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  bannerText,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: bannerColor,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Flow arrow — colored by whether data is flowing between layers ──

  Widget _buildFlowArrow(_FlowLayer from, _FlowLayer to) {
    final fromHealthy = from.nodes.every((n) => n.status == HealthStatus.healthy);
    final toHealthy = to.nodes.every((n) => n.status == HealthStatus.healthy);
    final flowing = fromHealthy && toHealthy;

    final color =
        flowing ? const Color(0xFF4CAF50) : Colors.white.withValues(alpha: 0.12);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Column(
        children: [
          Container(width: 2, height: 10, color: color),
          AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) => Icon(
              Icons.arrow_downward_rounded,
              size: 18,
              color: flowing
                  ? color.withValues(alpha: _pulseAnimation.value)
                  : color,
            ),
          ),
          Container(width: 2, height: 10, color: color),
        ],
      ),
    );
  }

  // ── Layer card ──

  Widget _buildLayerCard(_FlowLayer layer) {
    final healthy =
        layer.nodes.where((n) => n.status == HealthStatus.healthy).length;
    final total = layer.nodes.length;
    final allHealthy = healthy == total && total > 0;
    final hasIssues = layer.nodes.any((n) =>
        n.status == HealthStatus.critical ||
        n.status == HealthStatus.warning);

    final Color headerAccent;
    if (hasIssues) {
      headerAccent = const Color(0xFFE53935);
    } else if (allHealthy) {
      headerAccent = const Color(0xFF4CAF50);
    } else {
      headerAccent = layer.color;
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF151B2C),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Accent bar
          Container(
            height: 3,
            decoration: BoxDecoration(
              color: headerAccent,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
              ),
            ),
          ),
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: layer.color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(layer.icon, color: layer.color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        layer.title,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: layer.color,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        layer.subtitle,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF8B95A8),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: headerAccent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$healthy/$total',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: headerAccent,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Nodes
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 14),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: layer.nodes.map(_buildNodeChip).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ── Node chip with live timestamp ──

  Widget _buildNodeChip(_FlowNode node) {
    final color = _colorFor(node.status);
    final label = _statusLabel(node.status);
    final timeAgo = node.lastChecked != null
        ? _timeAgo(node.lastChecked!)
        : 'never';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.15)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Status icon with pulse for healthy nodes
          node.status == HealthStatus.healthy
              ? AnimatedBuilder(
                  animation: _pulseAnimation,
                  builder: (context, child) => Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: color.withValues(
                          alpha: 0.08 + _pulseAnimation.value * 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.check_rounded, color: color, size: 14),
                  ),
                )
              : Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    node.status == HealthStatus.noData
                        ? Icons.remove_rounded
                        : Icons.close_rounded,
                    color: color,
                    size: 14,
                  ),
                ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    node.name,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  if (node.testType != null) ...[
                    const SizedBox(width: 6),
                    _testTypeBadge(node.testType!),
                  ],
                ],
              ),
              const SizedBox(height: 2),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.schedule_rounded,
                      size: 9, color: Color(0xFF8B95A8)),
                  const SizedBox(width: 2),
                  Text(
                    timeAgo,
                    style: const TextStyle(
                      fontSize: 9,
                      color: Color(0xFF8B95A8),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _testTypeBadge(String type) {
    // Shorten & color-code to distinguish Emulated (API) vs Browser Test (UI)
    final isApi = type.toLowerCase().contains('api');
    final label = isApi ? 'API' : type == 'Browser Test' ? 'UI' : type;
    final color = isApi ? const Color(0xFF1565C0) : const Color(0xFF7B1FA2);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 8,
          fontWeight: FontWeight.w700,
          color: color,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  Color _colorFor(HealthStatus status) {
    switch (status) {
      case HealthStatus.healthy:
        return const Color(0xFF4CAF50);
      case HealthStatus.warning:
        return const Color(0xFFFFA726);
      case HealthStatus.critical:
        return const Color(0xFFE53935);
      case HealthStatus.noData:
        return const Color(0xFF8B95A8);
    }
  }

  String _statusLabel(HealthStatus status) {
    switch (status) {
      case HealthStatus.healthy:
        return 'Flowing';
      case HealthStatus.warning:
        return 'Degraded';
      case HealthStatus.critical:
        return 'Blocked';
      case HealthStatus.noData:
        return 'No Data';
    }
  }
}

// ── Internal models ──

class _FlowNode {
  final String name;
  final IconData icon;
  final HealthStatus status;
  final DateTime? lastChecked;
  final String? testType;

  const _FlowNode({
    required this.name,
    required this.icon,
    required this.status,
    this.lastChecked,
    this.testType,
  });
}

class _FlowLayer {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final List<_FlowNode> nodes;

  const _FlowLayer({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.nodes,
  });
}
