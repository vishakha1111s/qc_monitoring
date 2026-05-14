import 'package:flutter/material.dart';
import '../models/monitoring_models.dart';

class JourneyCard extends StatelessWidget {
  final JourneyDefinition journey;
  final List<Feature> allFeatures;
  final VoidCallback onTap;

  const JourneyCard({
    super.key,
    required this.journey,
    required this.allFeatures,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final status = journey.overallStatus(allFeatures);
    final statusColor = _colorFor(status);
    final stepsWorking = journey.steps
        .where((s) => s.resolveStatus(allFeatures) == HealthStatus.healthy)
        .length;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: const Color(0xFF151B2C),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          splashColor: statusColor.withValues(alpha: 0.12),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border:
                  Border.all(color: Colors.white.withValues(alpha: 0.06)),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header row
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(journey.icon,
                                color: statusColor, size: 24),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  journey.name,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.3,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  journey.description,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF8B95A8),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _statusBadge(status),
                        ],
                      ),
                      const SizedBox(height: 14),
                      // Step dots preview
                      Row(
                        children: [
                          ...journey.steps.asMap().entries.map((entry) {
                            final stepStatus =
                                entry.value.resolveStatus(allFeatures);
                            final isLast =
                                entry.key == journey.steps.length - 1;
                            return Expanded(
                              child: Row(
                                children: [
                                  _stepDot(stepStatus),
                                  if (!isLast)
                                    Expanded(
                                      child: Container(
                                        height: 2,
                                        color: _colorFor(stepStatus)
                                            .withValues(alpha: 0.3),
                                      ),
                                    ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$stepsWorking of ${journey.steps.length} steps working',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF8B95A8),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _stepDot(HealthStatus status) {
    final color = _colorFor(status);
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.3),
            blurRadius: 4,
            spreadRadius: 1,
          ),
        ],
      ),
    );
  }

  Widget _statusBadge(HealthStatus status) {
    final color = _colorFor(status);
    final label = _labelFor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 11,
        ),
      ),
    );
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
        return Colors.grey;
    }
  }

  String _labelFor(HealthStatus status) {
    switch (status) {
      case HealthStatus.healthy:
        return 'Working';
      case HealthStatus.warning:
        return 'Unstable';
      case HealthStatus.critical:
        return 'Down';
      case HealthStatus.noData:
        return 'No Data';
    }
  }
}
