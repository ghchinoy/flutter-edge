import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/teachable_class.dart';

/// Engine that performs few-shot on-device classification using Cosine Similarity
/// and Temperature-scaled Softmax over recorded embedding centroids.
class ClassifierEngine {
  /// Softmax temperature parameter: lower values (e.g. 0.1) sharpen probabilities,
  /// higher values (e.g. 0.3) soften them.
  final double temperature;

  final List<TeachableClass> _classes = [];

  ClassifierEngine({this.temperature = 0.14}) {
    _initializeDefaultClasses();
  }

  List<TeachableClass> get classes => List.unmodifiable(_classes);

  void _initializeDefaultClasses() {
    _classes.addAll([
      TeachableClass(
        id: 'class_1',
        name: 'Target Object A',
        color: const Color(0xFF10B981), // Emerald green
      ),
      TeachableClass(
        id: 'class_2',
        name: 'Target Object B',
        color: const Color(0xFF6366F1), // Indigo
      ),
      TeachableClass(
        id: 'class_3',
        name: 'Background / Empty',
        color: const Color(0xFFF59E0B), // Amber
      ),
    ]);
  }

  /// Adds a new class to classify.
  TeachableClass addClass(String name, Color color) {
    final newClass = TeachableClass(
      id: 'class_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      color: color,
    );
    _classes.add(newClass);
    return newClass;
  }

  /// Renames an existing class.
  void updateClassName(String classId, String newName) {
    final target = _classes.firstWhere((c) => c.id == classId);
    target.name = newName;
  }

  /// Updates a class's accent color.
  void updateClassColor(String classId, Color newColor) {
    final target = _classes.firstWhere((c) => c.id == classId);
    target.color = newColor;
  }

  /// Removes a class.
  void removeClass(String classId) {
    _classes.removeWhere((c) => c.id == classId);
  }

  /// Adds an embedding sample to the specified class.
  void addSample(String classId, List<double> embedding) {
    final target = _classes.firstWhere((c) => c.id == classId);
    target.addSample(embedding);
  }

  /// Clears all recorded samples for a class.
  void clearSamples(String classId) {
    final target = _classes.firstWhere((c) => c.id == classId);
    target.clearSamples();
  }

  /// Clears all samples across all classes.
  void clearAllSamples() {
    for (final c in _classes) {
      c.clearSamples();
    }
  }

  /// Resets classes back to default initial state.
  void resetToDefaults() {
    _classes.clear();
    _initializeDefaultClasses();
  }

  /// Classifies a live feature vector against the registered classes.
  ClassificationResult classify(List<double> liveEmbedding, {int latencyMs = 0}) {
    final classesWithSamples = _classes.where((c) => c.hasSamples).toList();

    if (classesWithSamples.isEmpty) {
      final initialMap = {for (final c in _classes) c.id: 0.0};
      return ClassificationResult(
        winnerClassId: null,
        winnerClassName: null,
        winnerColor: null,
        confidence: 0.0,
        probabilities: initialMap,
        latencyMs: latencyMs,
        hasActiveClasses: false,
      );
    }

    // Compute cosine similarity to each class centroid
    final similarities = <String, double>{};
    for (final c in classesWithSamples) {
      final centroid = c.centroid!;
      final sim = _cosineSimilarity(liveEmbedding, centroid);
      similarities[c.id] = sim;
    }

    // Single class special case
    if (classesWithSamples.length == 1) {
      final singleClass = classesWithSamples.first;
      final rawSim = similarities[singleClass.id]!;
      // Map [-1, 1] similarity to [0, 1] probability with threshold
      final prob = (rawSim.clamp(0.0, 1.0));
      final resultMap = {for (final c in _classes) c.id: 0.0};
      resultMap[singleClass.id] = prob;

      return ClassificationResult(
        winnerClassId: prob >= 0.5 ? singleClass.id : null,
        winnerClassName: prob >= 0.5 ? singleClass.name : null,
        winnerColor: prob >= 0.5 ? singleClass.color : null,
        confidence: prob,
        probabilities: resultMap,
        latencyMs: latencyMs,
        hasActiveClasses: true,
      );
    }

    // Multiple classes: temperature-scaled Softmax
    double maxSim = double.negativeInfinity;
    for (final sim in similarities.values) {
      if (sim > maxSim) maxSim = sim;
    }

    double sumExp = 0.0;
    final expMap = <String, double>{};
    for (final entry in similarities.entries) {
      final expVal = math.exp((entry.value - maxSim) / temperature);
      expMap[entry.key] = expVal;
      sumExp += expVal;
    }

    final resultMap = {for (final c in _classes) c.id: 0.0};
    String? topClassId;
    double topProb = 0.0;

    for (final entry in expMap.entries) {
      final prob = sumExp > 0 ? (entry.value / sumExp) : 0.0;
      resultMap[entry.key] = prob;
      if (prob > topProb) {
        topProb = prob;
        topClassId = entry.key;
      }
    }

    TeachableClass? winner;
    if (topClassId != null && topProb > 0.0) {
      winner = _classes.firstWhere((c) => c.id == topClassId);
    }

    return ClassificationResult(
      winnerClassId: winner?.id,
      winnerClassName: winner?.name,
      winnerColor: winner?.color,
      confidence: topProb,
      probabilities: resultMap,
      latencyMs: latencyMs,
      hasActiveClasses: true,
    );
  }

  double _cosineSimilarity(List<double> a, List<double> b) {
    if (a.length != b.length) return 0.0;
    double dot = 0.0;
    double normA = 0.0;
    double normB = 0.0;

    for (int i = 0; i < a.length; i++) {
      final ai = a[i];
      final bi = b[i];
      dot += ai * bi;
      normA += ai * ai;
      normB += bi * bi;
    }

    final denom = math.sqrt(normA) * math.sqrt(normB);
    if (denom == 0.0) return 0.0;
    return dot / denom;
  }
}
