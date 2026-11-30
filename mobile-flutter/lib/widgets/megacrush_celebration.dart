import 'package:flutter/material.dart';

class MegaCrushCelebration extends StatelessWidget {
  final String recipientName;

  const MegaCrushCelebration({required this.recipientName, super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text('💖'),
    );
  }
}