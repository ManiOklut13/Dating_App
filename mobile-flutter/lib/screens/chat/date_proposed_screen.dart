import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/chat_profile_models.dart';
import "date_plan_models.dart";
import "after_the_date_screen.dart";

/// Confirmation screen shown after a date has been proposed matching Image 2.
class DateProposedScreen extends StatelessWidget {
  const DateProposedScreen({
    super.key,
    this.partner,
    required this.partnerName,
    required this.dateTitle,
    required this.dateTime,
    required this.duration,
    required this.splitLabel,
    required this.coinCost,
    required this.proposalNotes,
    required this.partnerNotes,
    required this.todos,
    this.mode = DateMode.virtual,
    this.fromChat = false,
    this.meetupId,
  });

  final ChatConversationModel? partner;
  final String partnerName;
  final String dateTitle;
  final DateTime dateTime;
  final int duration;
  final String splitLabel;
  final int coinCost;
  final String proposalNotes;
  final String partnerNotes;
  final List<dynamic> todos;
  final DateMode mode;
  final bool fromChat;
  final String? meetupId;

  void _backToChat(BuildContext context) {
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final whenText = DateFormat('MMMM d, yyyy ·\nh:mm a').format(dateTime);

    return Scaffold(
      backgroundColor: const Color(0xFF0E0914),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(
            children: [
              const SizedBox(height: 16),
              _HeroBadge(),
              const SizedBox(height: 22),
              const Text(
                'Date Proposed!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '$partnerName will get your invite in chat. You\'ll be notified as soon as she responds.',
                textAlign: TextAlign.center,
                maxLines: 2,
                style: const TextStyle(
                  color: Color(0xFF9E95AA),
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 28),
              _SummaryCard(
                dateTitle: dateTitle,
                partnerName: partnerName,
                whenText: whenText,
                duration: duration,
                splitLabel: splitLabel,
                coinCost: coinCost,
                mode: mode,
              ),
              const Spacer(),
              _PrimaryButton(
                label: 'Back to chat',
                onPressed: () => _backToChat(context),
              ),
              const SizedBox(height: 12),
              _SecondaryButton(
                label: 'View After the Date',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AfterTheDateScreen(
                        partnerName: partnerName,
                        dateTitle: dateTitle,
                        dateTime: dateTime,
                        durationMinutes: duration,
                        mode: mode,
                        splitLabel: splitLabel,
                        coinCost: coinCost,
                        rating: 0,
                        photos: const [],
                        highlights: const [],
                        memoryNote: proposalNotes,
                        shareToggle: true,
                        meetupId: meetupId,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 88,
      height: 88,
      child: CustomPaint(
        painter: _DashedCirclePainter(),
        child: Center(
          child: Stack(
            alignment: Alignment.center,
            children: [
              Transform.translate(
                offset: const Offset(-8, -2),
                child: const Icon(Icons.favorite,
                    color: Color(0xFFFF2D55), size: 38),
              ),
              Transform.translate(
                offset: const Offset(8, 4),
                child: const Icon(Icons.favorite,
                    color: Color(0xFF8B5CF6), size: 34),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFDF1B7C).withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    const dashWidth = 5.0;
    const dashSpace = 4.0;
    final radius = size.width / 2 - 2;
    final circumference = 2 * math.pi * radius;
    final dashCount = (circumference / (dashWidth + dashSpace)).floor();
    for (int i = 0; i < dashCount; i++) {
      final startAngle = (i * (dashWidth + dashSpace)) / radius;
      final sweep = dashWidth / radius;
      canvas.drawArc(
        Rect.fromCircle(
            center: Offset(size.width / 2, size.height / 2), radius: radius),
        startAngle,
        sweep,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.dateTitle,
    required this.partnerName,
    required this.whenText,
    required this.duration,
    required this.splitLabel,
    required this.coinCost,
    required this.mode,
  });

  final String dateTitle;
  final String partnerName;
  final String whenText;
  final int duration;
  final String splitLabel;
  final int coinCost;
  final DateMode mode;

  @override
  Widget build(BuildContext context) {
    final modeLabel =
        mode == DateMode.offline ? 'Offline Date' : 'Virtual Date';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF160F22),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF2B1F3C)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFDF1B7C),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.calendar_month,
                    color: Colors.white, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dateTitle,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$modeLabel with $partnerName',
                      style: const TextStyle(
                        color: Color(0xFF9E95AA),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(color: Color(0xFF261936), height: 1),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _DetailCell(label: 'WHEN', value: whenText),
              ),
              Expanded(
                child: _DetailCell(label: 'DURATION', value: '$duration min'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _DetailCell(label: 'SPLIT BILL', value: splitLabel),
              ),
              Expanded(
                child: _DetailCell(
                  label: 'COST',
                  value: '$coinCost coins',
                  leadingIcon: Icons.monetization_on,
                  iconColor: const Color(0xFFFFC94D),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailCell extends StatelessWidget {
  const _DetailCell({
    required this.label,
    required this.value,
    this.leadingIcon,
    this.iconColor,
  });

  final String label;
  final String value;
  final IconData? leadingIcon;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF8E849E),
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            if (leadingIcon != null) ...[
              Icon(leadingIcon, size: 16, color: iconColor ?? Colors.white),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        height: 54,
        width: double.infinity,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFFDF1B7C),
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFDF1B7C).withValues(alpha: 0.35),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _SecondaryButton extends StatelessWidget {
  const _SecondaryButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        height: 54,
        width: double.infinity,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFF160F22),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: const Color(0xFF2B1F3C)),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}
