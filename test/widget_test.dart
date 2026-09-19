import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_edge/models/teachable_class.dart';
import 'package:flutter_edge/ui/widgets/class_progress_tile.dart';
import 'package:flutter_edge/ui/widgets/decision_status_bar.dart';

void main() {
  testWidgets('DecisionStatusBar renders correctly with no samples in Dark mode', (WidgetTester tester) async {
    const result = ClassificationResult(
      confidence: 0.0,
      probabilities: {},
      latencyMs: 14,
      hasActiveClasses: false,
    );

    await tester.pumpWidget(
      const MaterialApp(
        themeMode: ThemeMode.dark,
        home: Scaffold(
          body: DecisionStatusBar(
            result: result,
            fps: 15,
            isMockMode: true,
            isDarkMode: true,
          ),
        ),
      ),
    );

    expect(find.text('No classes trained yet'), findsOneWidget);
    expect(find.text('14 ms • 15 FPS'), findsOneWidget);
  });

  testWidgets('DecisionStatusBar renders winning class and toggles theme in Light mode', (WidgetTester tester) async {
    bool themeToggled = false;
    const result = ClassificationResult(
      winnerClassId: 'class_1',
      winnerClassName: 'Coffee Mug',
      winnerColor: Color(0xFF10B981),
      confidence: 0.94,
      probabilities: {'class_1': 0.94},
      latencyMs: 22,
      hasActiveClasses: true,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.light(),
        themeMode: ThemeMode.light,
        home: Scaffold(
          body: DecisionStatusBar(
            result: result,
            fps: 18,
            isMockMode: false,
            isDarkMode: false,
            onToggleTheme: () => themeToggled = true,
          ),
        ),
      ),
    );

    expect(find.text('Coffee Mug'), findsOneWidget);
    expect(find.text('Confidence: 94%'), findsOneWidget);

    // Tap theme toggle button
    await tester.tap(find.byIcon(Icons.dark_mode_outlined));
    expect(themeToggled, isTrue);
  });

  testWidgets('ClassProgressTile displays name, percentage, and hold button in Light mode', (WidgetTester tester) async {
    final teachableClass = TeachableClass(
      id: 'test_1',
      name: 'Water Bottle',
      color: Colors.blue,
    );

    bool recordingStarted = false;
    bool recordingStopped = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.light(),
        themeMode: ThemeMode.light,
        home: Scaffold(
          body: ClassProgressTile(
            item: teachableClass,
            probability: 0.85,
            isRecording: false,
            onStartRecording: () => recordingStarted = true,
            onStopRecording: () => recordingStopped = true,
            onRename: () {},
            onClearSamples: () {},
            onDelete: () {},
          ),
        ),
      ),
    );

    expect(find.text('Water Bottle'), findsOneWidget);
    expect(find.text('85%'), findsOneWidget);
    expect(find.text('0 samples'), findsOneWidget);
    expect(find.text('Hold to Train'), findsOneWidget);

    // Tap and hold
    final gesture = await tester.startGesture(tester.getCenter(find.text('Hold to Train')));
    await tester.pump();
    expect(recordingStarted, isTrue);

    await gesture.up();
    await tester.pump();
    expect(recordingStopped, isTrue);
  });
}
