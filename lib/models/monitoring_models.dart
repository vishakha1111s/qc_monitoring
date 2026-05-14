import 'package:flutter/material.dart';

class ApplicationData {
  final String applicationName;
  final String applicationShortName;
  final List<Feature> features;

  ApplicationData({
    required this.applicationName,
    required this.applicationShortName,
    required this.features,
  });

  factory ApplicationData.fromJson(Map<String, dynamic> json) {
    return ApplicationData(
      applicationName: json['applicationName'] ?? '',
      applicationShortName: json['applicationShortName'] ?? '',
      features: (json['features'] as List<dynamic>?)
              ?.map((e) => Feature.fromJson(e))
              .toList() ??
          [],
    );
  }
}

class Feature {
  final int featureId;
  final String featureName;
  final int greenWavesCount;
  final int allWavesCount;
  final FeaturePercentage featurePercentage;
  final List<Wave> waves;

  Feature({
    required this.featureId,
    required this.featureName,
    required this.greenWavesCount,
    required this.allWavesCount,
    required this.featurePercentage,
    required this.waves,
  });

  factory Feature.fromJson(Map<String, dynamic> json) {
    return Feature(
      featureId: json['featureId'] ?? 0,
      featureName: json['featureName'] ?? '',
      greenWavesCount: json['greenWavesCount'] ?? 0,
      allWavesCount: json['allWavesCount'] ?? 0,
      featurePercentage:
          FeaturePercentage.fromJson(json['featurePercentage'] ?? {}),
      waves: (json['waves'] as List<dynamic>?)
              ?.map((e) => Wave.fromJson(e))
              .toList() ??
          [],
    );
  }

  /// Status based on the last wave's isOkay
  HealthStatus get overallStatus {
    if (waves.isEmpty) return HealthStatus.noData;
    return waves.last.isOkay ? HealthStatus.healthy : HealthStatus.critical;
  }

  /// When the last wave was checked
  DateTime? get lastCheckTime {
    if (waves.isEmpty) return null;
    return waves.last.lastCheckDateTime;
  }

  /// The monitoring type label
  String get monitoringType {
    if (featureName.startsWith('User-Simulated')) return 'Browser Test';
    if (featureName.startsWith('Emulated')) return 'API Test';
    if (featureName.startsWith('Log Based')) return 'Log Monitor';
    if (featureName.contains('QCINBOUND')) return 'HL7 Inbound';
    if (featureName == 'Health Check') return 'Health Check';
    return 'Monitor';
  }

  /// Human-readable name, stripping the test-type prefix
  String get displayName {
    return _friendlyNames[featureName] ?? _cleanName(featureName);
  }

  static String _cleanName(String raw) {
    final stripped = raw
        .replaceFirst(
            RegExp(r'^(Emulated|Log Based|User-Simulated)\s*-\s*'), '')
        .trim();
    return _friendlyNames[stripped] ?? stripped;
  }

  static const _friendlyNames = <String, String>{
    'Get Hospitals': 'Load Hospital List',
    'Get Patients': 'Load Patient List',
    'Add Patient': 'Add New Patient',
    'Hide Encounter': 'Hide Encounter',
    'Encounters': 'View Encounters',
    'Update Charge Assignment': 'Assign Charges',
    'Encounter Search': 'Search Encounters',
    'Coded Charges': 'View Coded Charges',
    'Get Cpts': 'Load CPT Codes',
    'Get Icds': 'Load ICD Codes',
    'Charges Save': 'Save Charges',
    'Charges Delete': 'Delete Charges',
    'Health Check': 'Health Check',
    'QCINBOUND-H18': 'HL7 Feed - Hospital 18',
    'QCINBOUND-H19': 'HL7 Feed - Hospital 19',
    'QCINBOUND-A84': 'HL7 Feed - Account 84',
  };
}

class FeaturePercentage {
  final double greenPercentage;
  final double redPercentage;
  final double grayPercentage;

  FeaturePercentage({
    required this.greenPercentage,
    required this.redPercentage,
    required this.grayPercentage,
  });

  factory FeaturePercentage.fromJson(Map<String, dynamic> json) {
    return FeaturePercentage(
      greenPercentage: (json['greenPercentage'] ?? 0).toDouble(),
      redPercentage: (json['redPercentage'] ?? 0).toDouble(),
      grayPercentage: (json['grayPercentage'] ?? 0).toDouble(),
    );
  }
}

class Wave {
  final int featureId;
  final String featureName;
  final bool isOkay;
  final bool isGap;
  final DateTime waveStartDateTime;
  final DateTime lastCheckDateTime;

  Wave({
    required this.featureId,
    required this.featureName,
    required this.isOkay,
    required this.isGap,
    required this.waveStartDateTime,
    required this.lastCheckDateTime,
  });

  factory Wave.fromJson(Map<String, dynamic> json) {
    return Wave(
      featureId: json['featureId'] ?? 0,
      featureName: json['featureName'] ?? '',
      isOkay: json['isOkay'] ?? false,
      isGap: json['isGap'] ?? false,
      waveStartDateTime: DateTime.parse(json['waveStartDateTime']),
      lastCheckDateTime: DateTime.parse(json['lastCheckDateTime']),
    );
  }

  WaveStatus get status {
    if (isGap) return WaveStatus.gap;
    if (isOkay) return WaveStatus.green;
    return WaveStatus.red;
  }
}

enum HealthStatus { healthy, warning, critical, noData }

enum WaveStatus { green, red, gap }

// ── User Journey definitions (multi-step flows) ──

class JourneyDefinition {
  final String name;
  final String description;
  final IconData icon;
  final List<JourneyStep> steps;

  const JourneyDefinition({
    required this.name,
    required this.description,
    required this.icon,
    required this.steps,
  });

  /// Overall status = worst status among steps
  HealthStatus overallStatus(List<Feature> allFeatures) {
    final statuses = steps.map((s) => s.resolveStatus(allFeatures)).toList();
    if (statuses.contains(HealthStatus.critical)) return HealthStatus.critical;
    if (statuses.contains(HealthStatus.warning)) return HealthStatus.warning;
    if (statuses.every((s) => s == HealthStatus.noData)) {
      return HealthStatus.noData;
    }
    if (statuses.contains(HealthStatus.noData)) return HealthStatus.warning;
    return HealthStatus.healthy;
  }
}

class JourneyStep {
  final String name;
  final int featureId;

  const JourneyStep({required this.name, required this.featureId});

  HealthStatus resolveStatus(List<Feature> allFeatures) {
    final match = allFeatures.where((f) => f.featureId == featureId);
    if (match.isEmpty) return HealthStatus.noData;
    return match.first.overallStatus;
  }

  Feature? resolveFeature(List<Feature> allFeatures) {
    final match = allFeatures.where((f) => f.featureId == featureId);
    return match.isEmpty ? null : match.first;
  }
}


