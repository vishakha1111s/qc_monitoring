import 'package:flutter/material.dart';
import '../models/monitoring_models.dart';

class FeatureCard extends StatelessWidget {
  final Feature feature;
  final Color accentColor;

  const FeatureCard({
    super.key,
    required this.feature,
    this.accentColor = const Color(0xFF1565C0),
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(feature.overallStatus);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF121829),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.04)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Row(
          children: [
            // Thin left-edge status accent
            Container(width: 3, height: 54, color: statusColor),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            feature.displayName,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.2,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          _typeTag(feature.monitoringType),
                        ],
                      ),
                    ),
                    _statusBadge(feature.overallStatus),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _statusColor(HealthStatus status) {
    switch (status) {
      case HealthStatus.healthy:
        return const Color(0xFF4CAF50);
      case HealthStatus.warning:
        return const Color(0xFFFFA726);
      case HealthStatus.critical:
        return const Color(0xFFE53935);
      case HealthStatus.noData:
        return const Color(0xFF5C6578);
    }
  }

  Widget _typeTag(String type) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(
        type,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w600,
          color: accentColor.withValues(alpha: 0.9),
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  Widget _statusBadge(HealthStatus status) {
    String label;
    Color color;
    switch (status) {
      case HealthStatus.healthy:
        label = 'Working';
        color = const Color(0xFF4CAF50);
        break;
      case HealthStatus.warning:
        label = 'Unstable';
        color = const Color(0xFFFFA726);
        break;
      case HealthStatus.critical:
        label = 'Down';
        color = const Color(0xFFE53935);
        break;
      case HealthStatus.noData:
        label = 'No Data';
        color = Colors.grey;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 11,
        ),
      ),
    );
  }
}
