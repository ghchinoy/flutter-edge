import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../controllers/vision_classifier_controller.dart';
import '../widgets/add_class_dialog.dart';
import '../widgets/camera_viewfinder.dart';
import '../widgets/class_progress_tile.dart';
import '../widgets/decision_status_bar.dart';

/// The main live stream classifier screen with Light & Dark mode support.
class ClassifierScreen extends StatelessWidget {
  const ClassifierScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Consumer<VisionClassifierController>(
      builder: (context, controller, _) {
        if (controller.isInitializing) {
          return Scaffold(
            backgroundColor: theme.scaffoldBackgroundColor,
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(color: Color(0xFF0284C7)),
                  const SizedBox(height: 20),
                  Text(
                    'Loading MediaPipe Vision Embedder...',
                    style: TextStyle(
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Initializing TFLite isolate & camera pipeline',
                    style: TextStyle(
                      color: isDark ? Colors.white60 : const Color(0xFF64748B),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        if (controller.errorMessage != null) {
          return Scaffold(
            backgroundColor: theme.scaffoldBackgroundColor,
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
                    const SizedBox(height: 16),
                    Text(
                      controller.errorMessage!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: controller.initialize,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final panelBg = isDark ? const Color(0xFF111827) : const Color(0xFFFFFFFF);
        final titleTextColor = isDark ? Colors.white : const Color(0xFF0F172A);
        final subtitleTextColor = isDark
            ? Colors.white.withValues(alpha: 0.5)
            : const Color(0xFF64748B);
        final countBg = isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);
        final countTextColor = isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);

        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                // Upper Section: Viewfinder + Floating Status Decision Bar
                Expanded(
                  flex: 5,
                  child: Stack(
                    children: [
                      CameraViewfinder(
                        controller: controller.cameraController,
                        isMockMode: controller.isMockMode,
                        isProcessing: controller.isProcessingFrame,
                      ),
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: DecisionStatusBar(
                          result: controller.currentResult,
                          fps: controller.currentFps,
                          isMockMode: controller.isMockMode,
                          canSwitchCamera: true,
                          onSwitchCamera: controller.switchCamera,
                          isDarkMode: controller.isDarkMode,
                          onToggleTheme: controller.toggleTheme,
                        ),
                      ),
                    ],
                  ),
                ),

                // Lower Section: Classes List, Progress Bars & Controls
                Expanded(
                  flex: 6,
                  child: Container(
                    decoration: BoxDecoration(
                      color: panelBg,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.08),
                          blurRadius: 16,
                          offset: const Offset(0, -4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // Drag Handle & Header Row
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 12, 16, 8),
                          child: Column(
                            children: [
                              Container(
                                width: 36,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: isDark ? Colors.white24 : const Color(0xFFCBD5E1),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            'Monitored Classes',
                                            style: TextStyle(
                                              color: titleTextColor,
                                              fontSize: 17,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: countBg,
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              '${controller.classes.length}',
                                              style: TextStyle(
                                                color: countTextColor,
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Hold any button to capture training samples live',
                                        style: TextStyle(
                                          color: subtitleTextColor,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Spacer(),

                                  // Quick Theme Toggle in Header
                                  IconButton(
                                    icon: Icon(
                                      controller.isDarkMode
                                          ? Icons.light_mode_outlined
                                          : Icons.dark_mode_outlined,
                                      color: controller.isDarkMode
                                          ? Colors.amber
                                          : const Color(0xFF475569),
                                    ),
                                    onPressed: controller.toggleTheme,
                                    tooltip: controller.isDarkMode
                                        ? 'Switch to Light Mode'
                                        : 'Switch to Dark Mode',
                                  ),

                                  const SizedBox(width: 4),

                                  // Add Class Button
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF0284C7),
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                    ),
                                    onPressed: () async {
                                      final result = await showDialog<Map<String, dynamic>>(
                                        context: context,
                                        builder: (ctx) => const AddClassDialog(),
                                      );
                                      if (result != null) {
                                        controller.addClass(
                                          result['name'] as String,
                                          result['color'] as Color,
                                        );
                                      }
                                    },
                                    icon: const Icon(Icons.add, size: 18),
                                    label: const Text('Add Class', style: TextStyle(fontSize: 13)),
                                  ),

                                  // Overflow Menu
                                  PopupMenuButton<String>(
                                    icon: Icon(
                                      Icons.more_horiz,
                                      color: isDark ? Colors.white70 : const Color(0xFF475569),
                                    ),
                                    color: isDark ? const Color(0xFF334155) : Colors.white,
                                    onSelected: (val) {
                                      if (val == 'clear_all') {
                                        controller.clearAllSamples();
                                      } else if (val == 'reset') {
                                        controller.resetToDefaults();
                                      }
                                    },
                                    itemBuilder: (ctx) => [
                                      const PopupMenuItem(
                                        value: 'clear_all',
                                        child: Text(
                                          'Clear All Samples',
                                          style: TextStyle(color: Colors.amber),
                                        ),
                                      ),
                                      const PopupMenuItem(
                                        value: 'reset',
                                        child: Text(
                                          'Reset Classes to Default',
                                          style: TextStyle(color: Colors.redAccent),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        Divider(color: theme.dividerColor, height: 1),

                        // List of Classes & Progress Bars
                        Expanded(
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            itemCount: controller.classes.length,
                            itemBuilder: (context, index) {
                              final c = controller.classes[index];
                              final prob = controller.currentResult.probabilities[c.id] ?? 0.0;
                              final isRecording = controller.recordingClassId == c.id;

                              return ClassProgressTile(
                                item: c,
                                probability: prob,
                                isRecording: isRecording,
                                onStartRecording: () => controller.startRecording(c.id),
                                onStopRecording: () => controller.stopRecording(),
                                onRename: () async {
                                  final result = await showDialog<Map<String, dynamic>>(
                                    context: context,
                                    builder: (ctx) => AddClassDialog(
                                      initialName: c.name,
                                      initialColor: c.color,
                                      isEditing: true,
                                    ),
                                  );
                                  if (result != null) {
                                    controller.updateClassName(c.id, result['name'] as String);
                                    controller.updateClassColor(c.id, result['color'] as Color);
                                  }
                                },
                                onClearSamples: () => controller.clearSamples(c.id),
                                onDelete: () => controller.removeClass(c.id),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
