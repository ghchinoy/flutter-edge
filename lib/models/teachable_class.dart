import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Represents a user-defined or initial vision class with recorded embedding samples.
class TeachableClass {
  final String id;
  String name;
  Color color;
  final List<List<double>> samples;
  List<double>? _centroid;

  TeachableClass({
    required this.id,
    required this.name,
    required this.color,
    List<List<double>>? initialSamples,
  }) : samples = initialSamples ?? [] {
    if (samples.isNotEmpty) {
      _recomputeCentroid();
    }
  }

  /// Cached normalized centroid (mean feature vector) of all recorded samples.
  List<double>? get centroid => _centroid;

  int get sampleCount => samples.length;
  bool get hasSamples => samples.isNotEmpty;

  /// Adds a new embedding sample and recomputes the centroid vector.
  void addSample(List<double> embedding) {
    // Ensure the embedding is unit-length
    final normalized = _normalize(embedding);
    samples.add(normalized);
    _recomputeCentroid();
  }

  /// Removes all samples for this class.
  void clearSamples() {
    samples.clear();
    _centroid = null;
  }

  void _recomputeCentroid() {
    if (samples.isEmpty) {
      _centroid = null;
      return;
    }

    final dim = samples.first.length;
    final sum = List<double>.filled(dim, 0.0);

    for (final sample in samples) {
      for (int i = 0; i < dim; i++) {
        sum[i] += sample[i];
      }
    }

    // Normalize centroid
    _centroid = _normalize(sum);
  }

  static List<double> _normalize(List<double> vector) {
    double sumSq = 0.0;
    for (final v in vector) {
      sumSq += v * v;
    }
    final norm = math.sqrt(sumSq);
    if (norm == 0.0) return vector;

    return vector.map((v) => v / norm).toList();
  }
}

/// The output of a classification inference step.
class ClassificationResult {
  final String? winnerClassId;
  final String? winnerClassName;
  final Color? winnerColor;
  final double confidence; // 0.0 to 1.0
  final Map<String, double> probabilities; // classId -> probability [0.0, 1.0]
  final int latencyMs;
  final bool hasActiveClasses;

  const ClassificationResult({
    this.winnerClassId,
    this.winnerClassName,
    this.winnerColor,
    required this.confidence,
    required this.probabilities,
    required this.latencyMs,
    required this.hasActiveClasses,
  });

  factory ClassificationResult.empty({int latencyMs = 0}) {
    return ClassificationResult(
      confidence: 0.0,
      probabilities: {},
      latencyMs: latencyMs,
      hasActiveClasses: false,
    );
  }
}
