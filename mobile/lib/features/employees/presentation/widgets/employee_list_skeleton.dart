import 'package:flutter/material.dart';

/// Grey placeholder cards shaped like EmployeeCard, shown while loading.
class EmployeeListSkeleton extends StatefulWidget {
  const EmployeeListSkeleton({super.key});

  @override
  State<EmployeeListSkeleton> createState() => _EmployeeListSkeletonState();
}

class _EmployeeListSkeletonState extends State<EmployeeListSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    lowerBound: 0.45,
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading employees',
      child: FadeTransition(
        opacity: _pulse,
        child: ListView.builder(
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 6,
          itemBuilder: (_, _) => const _SkeletonCard(),
        ),
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();

  @override
  Widget build(BuildContext context) {
    final block = Theme.of(context).colorScheme.surfaceContainerHighest;
    Widget bar(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: block,
        borderRadius: BorderRadius.circular(6),
      ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(radius: 22, backgroundColor: block),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    bar(140, 14),
                    const SizedBox(height: 8),
                    bar(100, 12),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                bar(70, 10),
                const SizedBox(width: 12),
                bar(110, 10),
                const SizedBox(width: 12),
                bar(50, 10),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
