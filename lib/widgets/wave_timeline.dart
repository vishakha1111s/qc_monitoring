import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/monitoring_models.dart';

class WaveTimeline extends StatelessWidget {
  final List<Wave> waves;
  final DateTime startDate;
  final DateTime endDate;

  const WaveTimeline({
    super.key,
    required this.waves,
    required this.startDate,
    required this.endDate,
  });

  @override
  Widget build(BuildContext context) {
    final totalDuration = endDate.difference(startDate).inSeconds;
    if (totalDuration <= 0 || waves.isEmpty) {
      return Container(
        height: 28,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Center(
          child: Text(
            'No data available',
            style: TextStyle(
              fontSize: 10,
              color: Color(0xFF8B95A8),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Timeline bar
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 28,
            child: Row(
              children: waves.map((wave) {
                final waveDuration = wave.lastCheckDateTime
                    .difference(wave.waveStartDateTime)
                    .inSeconds;
                final fraction = waveDuration / totalDuration;

                Color color;
                switch (wave.status) {
                  case WaveStatus.green:
                    color = const Color(0xFF43A047);
                    break;
                  case WaveStatus.red:
                    color = const Color(0xFFE53935);
                    break;
                  case WaveStatus.gap:
                    color = const Color(0xFFE8EAF0);
                    break;
                }

                return Expanded(
                  flex: (fraction * 1000).round().clamp(1, 1000),
                  child: Tooltip(
                    preferBelow: false,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1A2E),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    textStyle: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                    ),
                    message: '${wave.status == WaveStatus.green ? "Working" : wave.status == WaveStatus.red ? "Failed" : "No data"}'
                        '\n${DateFormat('MMM d, HH:mm').format(wave.waveStartDateTime)} - ${DateFormat('MMM d, HH:mm').format(wave.lastCheckDateTime)}',
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 0.3),
                      color: color,
                      child: const SizedBox.expand(),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        const SizedBox(height: 6),
        // Date labels + legend
        Row(
          children: [
            Text(
              DateFormat('MMM d').format(startDate),
              style: TextStyle(
                fontSize: 9,
                color: const Color(0xFF8B95A8),
                fontWeight: FontWeight.w500,
              ),
            ),
            const Spacer(),
            _legendDot(const Color(0xFF43A047), 'OK'),
            const SizedBox(width: 8),
            _legendDot(const Color(0xFFE53935), 'Fail'),
            const SizedBox(width: 8),
            _legendDot(const Color(0xFFE8EAF0), 'Gap'),
            const Spacer(),
            Text(
              DateFormat('MMM d').format(endDate),
              style: TextStyle(
                fontSize: 9,
                color: const Color(0xFF8B95A8),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 3),
        Text(
          label,
          style: TextStyle(
            fontSize: 9,
            color: const Color(0xFF8B95A8),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
