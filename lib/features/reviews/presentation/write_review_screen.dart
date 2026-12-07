import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class WriteReviewScreen extends StatelessWidget {
  const WriteReviewScreen({super.key});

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
                'assets/images/screen_31_write_review.png',
                fit: BoxFit.cover,
                filterQuality: FilterQuality.high,
              ),
              _hitArea(
                left: 18 * scaleX,
                top: 52 * scaleY,
                width: 44 * scaleX,
                height: 44 * scaleY,
                onTap: () => context.go('/screen/30'),
              ),
              Positioned(
                left: 24 * scaleX,
                top: 478 * scaleY,
                width: 342 * scaleX,
                height: 150 * scaleY,
                child: const TextField(
                  maxLines: 5,
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: 'Yorumunuz',
                  ),
                ),
              ),
              _hitArea(
                left: 24 * scaleX,
                right: null,
                top: 696 * scaleY,
                width: 342 * scaleX,
                height: 54 * scaleY,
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
    double? right,
    required double top,
    required double width,
    required double height,
    required VoidCallback onTap,
  }) {
    return Positioned(
      left: left,
      right: right,
      top: top,
      width: width,
      height: height,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: onTap,
      ),
    );
  }
}
