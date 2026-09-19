import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

void main() {
  test('Test reshape on flat list for interpreter input', () async {
    final modelFile = File('assets/models/mobilenet_v3_small.tflite');
    final interpreter = Interpreter.fromFile(modelFile);

    // Flat Float32 list of 1 * 224 * 224 * 3 = 150,528 elements
    final flatList = List<double>.filled(1 * 224 * 224 * 3, 0.5);
    final reshapedInput = flatList.reshape([1, 224, 224, 3]);

    final output = List.filled(1 * 1024, 0.0).reshape([1, 1024]);
    interpreter.run(reshapedInput, output);

    final vector = List<double>.from(output[0]);
    expect(vector.length, 1024);
    interpreter.close();
  });
}
