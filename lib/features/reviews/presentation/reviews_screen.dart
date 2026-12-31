import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../mechanics/data/mechanic_model.dart';
import '../../mechanics/data/mechanic_repository.dart';

class ReviewsScreen extends StatefulWidget {
  const ReviewsScreen({super.key, this.mechanicId});

  final String? mechanicId;

  @override
  State<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends State<ReviewsScreen> {
  final _repository = MechanicRepository();

  @override
  Widget build(BuildContext context) {
    final mechanicId = widget.mechanicId;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Geri',
          onPressed: () => goBack(context),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        title: const Text('Değerlendirmeler',
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: mechanicId == null
          ? AppStateView(
              icon: Icons.reviews_outlined,
              title: 'Bir usta seçin',
              description: 'Değerlendirmeler usta profillerinde listelenir.',
              actionLabel: 'Ustaları keşfet',
              onAction: () => context.push('/screen/07'),
            )
          : AsyncLoader<List<MechanicReview>>(
              load: () => _repository.fetchReviews(mechanicId),
              builder: (context, reviews, _) {
                if (reviews.isEmpty) {
                  return const AppStateView(
                    icon: Icons.star_border_rounded,
                    title: 'Henüz değerlendirme yok',
                    description:
                        'Değerlendirmeler, teslim edilen servis işlerinin müşterileri tarafından yazılır.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: reviews.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, index) => _ReviewCard(reviews[index]),
                );
              },
            ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard(this.review);

  final MechanicReview review;

  @override
  Widget build(BuildContext context) {
    final details = [
      if ((review.vehicleLabel ?? '').isNotEmpty) review.vehicleLabel!,
      if (review.createdAt != null) formatDate(review.createdAt!),
    ].join(' • ');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(review.reviewerName,
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
                Text('★ ${review.rating}',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
              ],
            ),
            if (details.isNotEmpty)
              Text(details,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary)),
            if (review.comment.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(review.comment),
            ],
          ],
        ),
      ),
    );
  }
}
