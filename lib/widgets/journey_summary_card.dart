import 'package:flutter/material.dart';
import '../models/monitoring_models.dart';

class JourneySummaryCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> gradientColors;
  final List<Feature> features;
  final VoidCallback onTap;

  const JourneySummaryCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradientColors,
    required this.features,
    required this.onTap,
  });

  Color get _primaryColor => gradientColors.first;

  @override
  Widget build(BuildContext context) {
    final workingCount =
        features.where((f) => f.overallStatus == HealthStatus.healthy).length;
    final issueCount = features
        .where((f) =>
            f.overallStatus == HealthStatus.critical ||
            f.overallStatus == HealthStatus.warning)
        .length;
    final noDataCount =
        features.where((f) => f.overallStatus == HealthStatus.noData).length;
    final totalCount = features.length;

    // Plain-language overall status
    String statusText;
    Color statusColor;
    IconData statusIcon;
    if (issueCount == 0 && workingCount > 0) {
      statusText = 'All systems working';
      statusColor = const Color(0xFF4CAF50);
      statusIcon = Icons.check_circle_rounded;
    } else if (issueCount > 0) {
      statusText = '$issueCount issue${issueCount > 1 ? 's' : ''} detected';
      statusColor = const Color(0xFFE53935);
      statusIcon = Icons.error_rounded;
    } else {
      statusText = 'No recent data';
      statusColor = Colors.grey;
      statusIcon = Icons.hourglass_empty_rounded;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          splashColor: _primaryColor.withValues(alpha: 0.08),
          highlightColor: _primaryColor.withValues(alpha: 0.04),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.grey.withValues(alpha: 0.08)),
            ),
            child: Column(
              children: [
                // Gradient accent top bar
                Container(
                  height: 4,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: gradientColors),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(20),
                      topRight: Radius.circular(20),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 16, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Icon + Title row
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  gradientColors.first.withValues(alpha: 0.12),
                                  gradientColors.last.withValues(alpha: 0.06),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(icon, color: _primaryColor, size: 26),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  subtitle,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.arrow_forward_ios_rounded,
                              color: Colors.grey.shade400,
                              size: 14,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Plain-language status banner
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.07),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(statusIcon, size: 18, color: statusColor),
                            const SizedBox(width: 10),
                            Text(
                              statusText,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: statusColor,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '$totalCount checks',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Simple stat pills
                      Row(
                        children: [
                          _statPill(
                            '$workingCount',
                            'Working',
                            const Color(0xFF4CAF50),
                          ),
                          const SizedBox(width: 8),
                          _statPill(
                            '$issueCount',
                            'Issues',
                            const Color(0xFFE53935),
                          ),
                          const SizedBox(width: 8),
                          _statPill(
                            '$noDataCount',
                            'No Data',
                            Colors.grey,
                          ),
                        ],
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

  Widget _statPill(String value, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: color.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
