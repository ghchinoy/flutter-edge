import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_edge/services/classifier_engine.dart';

void main() {
  group('ClassifierEngine tests', () {
    test('Default classes are initialized', () {
      final engine = ClassifierEngine();
      expect(engine.classes.length, 3);
      expect(engine.classes[0].name, 'Target Object A');
      expect(engine.classes[1].name, 'Target Object B');
      expect(engine.classes[2].name, 'Background / Empty');
    });

    test('Add, update, and remove class', () {
      final engine = ClassifierEngine();
      final newClass = engine.addClass('Custom Item', Colors.blue);
      expect(engine.classes.length, 4);
      expect(engine.classes.last.id, newClass.id);

      engine.updateClassName(newClass.id, 'Updated Item');
      expect(engine.classes.last.name, 'Updated Item');

      engine.removeClass(newClass.id);
      expect(engine.classes.length, 3);
      expect(engine.classes.any((c) => c.id == newClass.id), isFalse);
    });

    test('Classification with empty samples returns no active classes', () {
      final engine = ClassifierEngine();
      final dummyVec = List.filled(1024, 0.1);
      final result = engine.classify(dummyVec);

      expect(result.hasActiveClasses, isFalse);
      expect(result.winnerClassId, isNull);
      expect(result.confidence, 0.0);
      expect(result.probabilities.length, 3);
    });

    test('Classification with samples calculates correct probabilities', () {
      final engine = ClassifierEngine(temperature: 0.1);

      // Create distinct orthogonal vectors for class 1 and class 2
      final vecA = List<double>.filled(1024, 0.0);
      vecA[0] = 1.0;

      final vecB = List<double>.filled(1024, 0.0);
      vecB[1] = 1.0;

      engine.addSample('class_1', vecA);
      engine.addSample('class_2', vecB);

      // Query with vector identical to class 1
      final queryA = List<double>.filled(1024, 0.0);
      queryA[0] = 1.0;

      final resultA = engine.classify(queryA);
      expect(resultA.hasActiveClasses, isTrue);
      expect(resultA.winnerClassId, 'class_1');
      expect(resultA.confidence, greaterThan(0.99));
      expect(resultA.probabilities['class_1']!, greaterThan(0.99));
      expect(resultA.probabilities['class_2']!, lessThan(0.01));

      // Query with vector identical to class 2
      final queryB = List<double>.filled(1024, 0.0);
      queryB[1] = 1.0;

      final resultB = engine.classify(queryB);
      expect(resultB.winnerClassId, 'class_2');
      expect(resultB.confidence, greaterThan(0.99));
    });
  });
}
