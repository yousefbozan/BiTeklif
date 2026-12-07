import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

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
                'assets/images/screen_32_profile.png',
                fit: BoxFit.cover,
                filterQuality: FilterQuality.high,
              ),
              _hitArea(
                left: 18 * scaleX,
                top: 52 * scaleY,
                width: 44 * scaleX,
                height: 44 * scaleY,
                onTap: () => context.go('/'),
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
                onTap: () {},
              ),
              for (final item in [
                (330.0, '/screen/26'),
                (376.0, '/screen/54'),
                (422.0, '/screen/28'),
                (468.0, '/screen/61'),
                (560.0, '/screen/51'),
                (606.0, '/screen/52'),
                (652.0, '/screen/50'),
                (698.0, '/screen/50'),
              ])
                _menuHitArea(
                  top: item.$1 * scaleY,
                  width: width - 48 * scaleX,
                  left: 24 * scaleX,
                  scaleY: scaleY,
                  onTap: () => context.push(item.$2),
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

  Widget _menuHitArea({
    required double top,
    required double left,
    required double width,
    required double scaleY,
    required VoidCallback onTap,
  }) {
    return Positioned(
      left: left,
      top: top,
      width: width,
      height: 46 * scaleY,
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
