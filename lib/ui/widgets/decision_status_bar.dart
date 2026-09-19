import 'package:flutter/material.dart';
import '../../models/teachable_class.dart';

/// Floating translucent status & decision bar positioned at the top of the viewfinder.
class DecisionStatusBar extends StatelessWidget {
  final ClassificationResult result;
  final int fps;
  final bool isMockMode;
  final VoidCallback? onSwitchCamera;
  final bool canSwitchCamera;
  final VoidCallback? onToggleTheme;
  final bool isDarkMode;

  const DecisionStatusBar({
    super.key,
    required this.result,
    required this.fps,
    required this.isMockMode,
    this.onSwitchCamera,
    this.canSwitchCamera = false,
    this.onToggleTheme,
    this.isDarkMode = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final winnerName = result.winnerClassName;
    final confidencePercent = (result.confidence * 100).clamp(0, 100).toStringAsFixed(0);
    final hasSamples = result.hasActiveClasses;

    Color statusColor;
    String statusTitle;
    String statusSubtitle;

    if (!hasSamples) {
      statusColor = isDark ? Colors.grey.shade400 : Colors.grey.shade500;
      statusTitle = 'No classes trained yet';
      statusSubtitle = 'Hold any class button below to train on-device';
    } else if (result.confidence >= 0.70 && winnerName != null) {
      statusColor = result.winnerColor ?? const Color(0xFF10B981);
      statusTitle = winnerName;
      statusSubtitle = 'Confidence: $confidencePercent%';
    } else if (result.confidence >= 0.40 && winnerName != null) {
      statusColor = Colors.amber.shade700;
      statusTitle = '$winnerName (?)';
      statusSubtitle = 'Moderate confidence: $confidencePercent%';
    } else {
      statusColor = isDark ? Colors.grey.shade400 : Colors.grey.shade500;
      statusTitle = 'Uncertain object';
      statusSubtitle = 'Move closer or add more training samples';
    }

    final cardBg = isDark
        ? const Color(0xDD1E293B) // Slate 800
        : const Color(0xF5FFFFFF); // Translucent Pure White

    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subtitleColor = isDark
        ? Colors.white.withValues(alpha: 0.75)
        : const Color(0xFF64748B); // Slate 500

    final pillBg = isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9);
    final pillTextColor = isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: statusColor.withValues(alpha: isDark ? 0.5 : 0.35),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Animated Pulse Indicator
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: statusColor,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: statusColor.withValues(alpha: isDark ? 0.6 : 0.4),
                  blurRadius: 8,
                  spreadRadius: 2,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),

          // Main Decision Text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  statusTitle,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  statusSubtitle,
                  style: TextStyle(
                    color: subtitleColor,
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Performance Diagnostics Pill
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: pillBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${result.latencyMs} ms • $fps FPS',
                  style: TextStyle(
                    color: pillTextColor,
                    fontSize: 11,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (isMockMode)
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Text(
                    'Simulated Feed',
                    style: TextStyle(
                      color: Colors.amber,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),

          // Switch camera if available
          if (canSwitchCamera) ...[
            const SizedBox(width: 6),
            IconButton(
              icon: Icon(
                Icons.flip_camera_ios_rounded,
                color: isDark ? Colors.white70 : const Color(0xFF475569),
              ),
              iconSize: 20,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: onSwitchCamera,
              tooltip: 'Switch Camera',
            ),
          ],

          // Theme Toggle Button
          if (onToggleTheme != null) ...[
            const SizedBox(width: 8),
            IconButton(
              icon: Icon(
                isDarkMode ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                color: isDark ? Colors.amber : const Color(0xFF475569),
              ),
              iconSize: 20,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: onToggleTheme,
              tooltip: isDarkMode ? 'Switch to Light Mode' : 'Switch to Dark Mode',
            ),
          ],
        ],
      ),
    );
  }
}
