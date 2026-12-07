import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class MaintenanceHistoryScreen extends StatelessWidget {
  const MaintenanceHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final scaleX = width / 390;
          final scaleY = constraints.maxHeight / 844;

          return Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                'assets/images/screen_28_maintenance_history.png',
                fit: BoxFit.cover,
                filterQuality: FilterQuality.high,
              ),
              _hitArea(
                left: 18 * scaleX,
                top: 52 * scaleY,
                width: 44 * scaleX,
                height: 44 * scaleY,
                onTap: () => context.go('/screen/27'),
              ),
              _bottomHitArea(
                left: 0,
                width: width / 5,
                scaleY: scaleY,
                onTap: () => context.go('/'),
              ),
              _bottomHitArea(
                left: width / 5,
                width: width / 5,
                scaleY: scaleY,
                onTap: () => context.go('/screen/07'),
              ),
              _bottomHitArea(
                left: 2 * width / 5,
                width: width / 5,
                scaleY: scaleY,
                onTap: () => context.go('/screen/26'),
              ),
              _bottomHitArea(
                left: 3 * width / 5,
                width: width / 5,
                scaleY: scaleY,
                onTap: () => context.go('/screen/21'),
              ),
              _bottomHitArea(
                left: 4 * width / 5,
                width: width / 5,
                scaleY: scaleY,
                onTap: () => context.go('/screen/32'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _hitArea({
    required double left,
    required double top,
    required double width,
    required double height,
    required VoidCallback onTap,
  }) {
    return Positioned(
      left: left,
      top: top,
      width: width,
      height: height,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: onTap,
      ),
    );
  }

  Widget _bottomHitArea({
    required double left,
    required double width,
    required double scaleY,
    required VoidCallback onTap,
  }) {
    return Positioned(
      left: left,
      bottom: 0,
      width: width,
      height: 74 * scaleY,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: onTap,
      ),
    );
  }
}
