import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

/// Camera viewfinder displaying the live feed or a simulated interactive viewport with
/// a targeting reticle.
class CameraViewfinder extends StatelessWidget {
  final CameraController? controller;
  final bool isMockMode;
  final bool isProcessing;

  const CameraViewfinder({
    super.key,
    required this.controller,
    required this.isMockMode,
    this.isProcessing = false,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Camera Feed or Mock Background
        if (!isMockMode && controller != null && controller!.value.isInitialized)
          Center(
            child: CameraPreview(controller!),
          )
        else
          _buildMockViewfinder(),

        // Subtle dark gradient vignette for contrast
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.5),
                  Colors.transparent,
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.7),
                ],
                stops: const [0.0, 0.2, 0.7, 1.0],
              ),
            ),
          ),
        ),

        // Targeting Focus Reticle in the center
        Center(
          child: _buildTargetingReticle(),
        ),
      ],
    );
  }

  Widget _buildMockViewfinder() {
    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.center,
          radius: 1.2,
          colors: [
            Color(0xFF1E293B),
            Color(0xFF0F172A),
          ],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.videocam_outlined,
              size: 54,
              color: Colors.white.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 12),
            Text(
              'Simulated Camera Feed',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Active on desktop/simulator without physical webcam',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.4),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTargetingReticle() {
    return Container(
      width: 224,
      height: 224,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isProcessing ? const Color(0x9938BDF8) : const Color(0x55FFFFFF),
          width: 2,
        ),
      ),
      child: Stack(
        children: [
          // Corner accents
          _buildCorner(Alignment.topLeft, top: true, left: true),
          _buildCorner(Alignment.topRight, top: true, left: false),
          _buildCorner(Alignment.bottomLeft, top: false, left: true),
          _buildCorner(Alignment.bottomRight, top: false, left: false),

          // Center crosshair
          Center(
            child: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.4),
                shape: BoxShape.circle,
              ),
            ),
          ),

          // Label
          Positioned(
            bottom: 8,
            left: 0,
            right: 0,
            child: Text(
              'CLASSIFIER FOCUS (224x224)',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: 9,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCorner(Alignment alignment, {required bool top, required bool left}) {
    return Align(
      alignment: alignment,
      child: Container(
        width: 16,
        height: 16,
        margin: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          border: Border(
            top: top ? const BorderSide(color: Color(0xFF38BDF8), width: 3) : BorderSide.none,
            bottom: !top ? const BorderSide(color: Color(0xFF38BDF8), width: 3) : BorderSide.none,
            left: left ? const BorderSide(color: Color(0xFF38BDF8), width: 3) : BorderSide.none,
            right: !left ? const BorderSide(color: Color(0xFF38BDF8), width: 3) : BorderSide.none,
          ),
        ),
      ),
    );
  }
}
