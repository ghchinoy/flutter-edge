import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/teachable_class.dart';

/// Interactive tile displaying a vision class, its live animated probability progress bar,
/// sample count, and the "Hold to Train" interaction.
class ClassProgressTile extends StatelessWidget {
  final TeachableClass item;
  final double probability; // 0.0 to 1.0
  final bool isRecording;
  final VoidCallback onStartRecording;
  final VoidCallback onStopRecording;
  final VoidCallback onRename;
  final VoidCallback onClearSamples;
  final VoidCallback onDelete;

  const ClassProgressTile({
    super.key,
    required this.item,
    required this.probability,
    required this.isRecording,
    required this.onStartRecording,
    required this.onStopRecording,
    required this.onRename,
    required this.onClearSamples,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final percent = (probability * 100).clamp(0.0, 100.0);

    final cardBg = isRecording
        ? item.color.withValues(alpha: isDark ? 0.15 : 0.12)
        : (isDark ? const Color(0xFF1E293B) : const Color(0xFFFFFFFF));

    final borderColor = isRecording
        ? item.color
        : (isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE2E8F0));

    final nameTextColor = isDark ? Colors.white : const Color(0xFF0F172A);

    final badgeBg = isRecording
        ? (isDark ? Colors.red.shade900 : Colors.red.shade600)
        : (isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9));

    final badgeTextColor = isRecording
        ? Colors.white
        : (isDark ? Colors.white70 : const Color(0xFF475569));

    final labelColor = isDark
        ? Colors.white.withValues(alpha: 0.5)
        : const Color(0xFF64748B);

    final trackBg = isDark ? const Color(0xFF0F172A) : const Color(0xFFE2E8F0);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: borderColor,
          width: isRecording ? 2 : 1,
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: Header (Color dot, Name, Sample badge, Actions menu)
          Row(
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: item.color,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: item.color.withValues(alpha: isDark ? 0.5 : 0.3),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  item.name,
                  style: TextStyle(
                    color: nameTextColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),

              // Samples badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isRecording) ...[
                      const Icon(Icons.fiber_manual_record, size: 10, color: Colors.white),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      isRecording ? 'Capturing' : '${item.sampleCount} samples',
                      style: TextStyle(
                        color: badgeTextColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 4),

              // Overflow Menu
              PopupMenuButton<String>(
                icon: Icon(
                  Icons.more_vert,
                  size: 18,
                  color: isDark ? Colors.white.withValues(alpha: 0.5) : const Color(0xFF94A3B8),
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                color: isDark ? const Color(0xFF334155) : Colors.white,
                onSelected: (val) {
                  if (val == 'rename') onRename();
                  if (val == 'clear') onClearSamples();
                  if (val == 'delete') onDelete();
                },
                itemBuilder: (ctx) => [
                  PopupMenuItem(
                    value: 'rename',
                    child: Row(
                      children: [
                        Icon(
                          Icons.edit_outlined,
                          size: 18,
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Rename',
                          style: TextStyle(
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'clear',
                    child: Row(
                      children: [
                        const Icon(Icons.refresh_outlined, size: 18, color: Colors.amber),
                        const SizedBox(width: 8),
                        Text(
                          'Clear Samples',
                          style: TextStyle(
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                        SizedBox(width: 8),
                        Text('Delete Class', style: TextStyle(color: Colors.redAccent)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Row 2: Animated Probability Bar & "Hold to Train" Button
          Row(
            children: [
              // Probability Progress Bar
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Probability',
                          style: TextStyle(
                            color: labelColor,
                            fontSize: 11,
                          ),
                        ),
                        Text(
                          '${percent.toStringAsFixed(0)}%',
                          style: TextStyle(
                            color: item.color,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Progress bar track with smooth Tween animation
                    TweenAnimationBuilder<double>(
                      duration: const Duration(milliseconds: 150),
                      curve: Curves.easeOutCubic,
                      tween: Tween<double>(begin: 0.0, end: probability),
                      builder: (context, animValue, _) {
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Stack(
                            children: [
                              Container(
                                height: 10,
                                color: trackBg,
                              ),
                              FractionallySizedBox(
                                widthFactor: animValue.clamp(0.0, 1.0),
                                child: Container(
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: item.color,
                                    borderRadius: BorderRadius.circular(6),
                                    boxShadow: [
                                      BoxShadow(
                                        color: item.color.withValues(alpha: isDark ? 0.6 : 0.35),
                                        blurRadius: 6,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 14),

              // "Hold to Train" Button
              GestureDetector(
                onTapDown: (_) {
                  HapticFeedback.mediumImpact();
                  onStartRecording();
                },
                onTapUp: (_) => onStopRecording(),
                onTapCancel: () => onStopRecording(),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: EdgeInsets.symmetric(
                    horizontal: isRecording ? 18 : 14,
                    vertical: isRecording ? 12 : 10,
                  ),
                  decoration: BoxDecoration(
                    color: isRecording
                        ? Colors.redAccent
                        : item.color.withValues(alpha: isDark ? 0.2 : 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isRecording ? Colors.red : item.color,
                      width: 1.5,
                    ),
                    boxShadow: isRecording
                        ? [
                            BoxShadow(
                              color: Colors.red.withValues(alpha: 0.5),
                              blurRadius: 10,
                              spreadRadius: 2,
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isRecording ? Icons.radio_button_checked : Icons.touch_app_outlined,
                        size: 16,
                        color: isRecording ? Colors.white : item.color,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isRecording ? 'TRAINING' : 'Hold to Train',
                        style: TextStyle(
                          color: isRecording ? Colors.white : item.color,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
