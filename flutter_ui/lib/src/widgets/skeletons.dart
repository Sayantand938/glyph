import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Skeleton loader widgets — pulsing placeholder blocks matching the OLED theme.
/// Mirrors React's Skeleton.jsx components.

class Skeleton extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;

  const Skeleton({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = 6,
  });

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.4, end: 0.8).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: AppColors.zinc800.withValues(alpha: _animation.value),
            borderRadius: BorderRadius.circular(widget.borderRadius),
          ),
        );
      },
    );
  }
}

/// Skeleton for a stat card (number + label).
class StatCardSkeleton extends StatelessWidget {
  const StatCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.zinc900.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.zinc800),
      ),
      child: const Column(
        children: [
          Skeleton(width: 48, height: 32),
          SizedBox(height: 8),
          Skeleton(width: 64, height: 12),
        ],
      ),
    );
  }
}

/// Skeleton row for the stat cards grid (5 cards).
class StatCardsSkeleton extends StatelessWidget {
  const StatCardsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(child: StatCardSkeleton()),
        SizedBox(width: 12),
        Expanded(child: StatCardSkeleton()),
        SizedBox(width: 12),
        Expanded(child: StatCardSkeleton()),
        SizedBox(width: 12),
        Expanded(child: StatCardSkeleton()),
        SizedBox(width: 12),
        Expanded(child: StatCardSkeleton()),
      ],
    );
  }
}

/// Skeleton for an action button.
class ActionButtonSkeleton extends StatelessWidget {
  const ActionButtonSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Skeleton(width: double.infinity, height: 56, borderRadius: 8);
  }
}

/// Skeleton for a chart panel.
class ChartSkeleton extends StatelessWidget {
  final double height;

  const ChartSkeleton({super.key, this.height = 128});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.zinc900.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.zinc800),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Skeleton(width: 96, height: 12),
          const SizedBox(height: 12),
          Skeleton(width: double.infinity, height: height),
        ],
      ),
    );
  }
}

/// Skeleton for a note card in Browse page.
class NoteCardSkeleton extends StatelessWidget {
  const NoteCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.zinc900.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.zinc800),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tags + badge row
          const Row(
            children: [
              Skeleton(width: 64, height: 20),
              SizedBox(width: 8),
              Skeleton(width: 80, height: 20),
              Spacer(),
              Skeleton(width: 56, height: 20),
            ],
          ),
          const SizedBox(height: 12),
          // Question
          const Skeleton(width: double.infinity, height: 20),
          const SizedBox(height: 12),
          // Options
          ...List.generate(4, (i) => const Padding(
            padding: EdgeInsets.only(bottom: 6),
            child: Skeleton(width: double.infinity, height: 36),
          )),
        ],
      ),
    );
  }
}

/// Skeleton list for Browse page.
class NoteListSkeleton extends StatelessWidget {
  final int count;

  const NoteListSkeleton({super.key, this.count = 3});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(count, (i) => const Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: NoteCardSkeleton(),
      )),
    );
  }
}

/// Skeleton for the study page — question + options.
class StudyCardSkeleton extends StatelessWidget {
  const StudyCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Tags
        const Row(
          children: [
            Skeleton(width: 64, height: 20),
            SizedBox(width: 8),
            Skeleton(width: 80, height: 20),
          ],
        ),
        const SizedBox(height: 16),
        // Question
        const Skeleton(width: double.infinity, height: 28),
        const SizedBox(height: 8),
        const Skeleton(width: 200, height: 28),
        const SizedBox(height: 24),
        // Options
        ...List.generate(4, (i) => const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Skeleton(width: double.infinity, height: 56, borderRadius: 8),
        )),
      ],
    );
  }
}

/// Skeleton for deck table rows on home page.
class DeckTableSkeleton extends StatelessWidget {
  final int rows;

  const DeckTableSkeleton({super.key, this.rows = 5});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(rows, (i) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: AppColors.zinc800, width: 0.5),
          ),
        ),
        child: const Row(
          children: [
            Skeleton(width: 20, height: 20),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Skeleton(width: 128, height: 16),
                  SizedBox(height: 6),
                  Skeleton(width: 80, height: 12),
                ],
              ),
            ),
            Skeleton(width: 48, height: 16),
            SizedBox(width: 16),
            Skeleton(width: 48, height: 16),
            SizedBox(width: 16),
            Skeleton(width: 48, height: 16),
          ],
        ),
      )),
    );
  }
}
