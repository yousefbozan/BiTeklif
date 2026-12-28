import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/friendly_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../mechanics/data/mechanic_repository.dart';

class WriteReviewScreen extends StatefulWidget {
  const WriteReviewScreen({super.key, this.jobId});

  final String? jobId;

  @override
  State<WriteReviewScreen> createState() => _WriteReviewScreenState();
}

class _WriteReviewScreenState extends State<WriteReviewScreen> {
  final _repository = MechanicRepository();

  @override
  Widget build(BuildContext context) {
    final jobId = widget.jobId;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Geri',
          onPressed: () => goBack(context),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        title: const Text('Servisi değerlendir',
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: jobId == null
          ? AppStateView(
              icon: Icons.rate_review_outlined,
              title: 'Teslim edilen bir iş seçin',
              description:
                  'Değerlendirme, teslim aldığınız servis işinin sayfasından yazılır.',
              actionLabel: 'Servis takibine git',
              onAction: () => context.push('/service-tracking'),
            )
          : SessionGate(
              builder: (_) => AsyncLoader<({int rating, String comment})?>(
                load: () => _repository.fetchMyReview(jobId),
                builder: (_, existing, __) => _ReviewForm(
                  repository: _repository,
                  jobId: jobId,
                  existing: existing,
                ),
              ),
            ),
    );
  }
}

class _ReviewForm extends StatefulWidget {
  const _ReviewForm(
      {required this.repository, required this.jobId, this.existing});

  final MechanicRepository repository;
  final String jobId;
  final ({int rating, String comment})? existing;

  @override
  State<_ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends State<_ReviewForm> {
  late int _rating = widget.existing?.rating ?? 0;
  late final _comment =
      TextEditingController(text: widget.existing?.comment ?? '');
  bool _saving = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _saving = true);
    try {
      await widget.repository.submitReview(
          jobId: widget.jobId, rating: _rating, comment: _comment.text);
      if (!mounted) return;
      showMessage(context, 'Değerlendirmeniz kaydedildi. Teşekkür ederiz.');
      goBack(context, fallback: '/service-tracking');
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('Aldığınız hizmeti puanlayın',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        Row(
          children: [
            for (var value = 1; value <= 5; value++)
              IconButton(
                tooltip: '$value puan',
                iconSize: 34,
                onPressed: () => setState(() => _rating = value),
                icon: Icon(
                  value <= _rating
                      ? Icons.star_rounded
                      : Icons.star_border_rounded,
                  color: AppColors.blue,
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _comment,
          minLines: 4,
          maxLines: 8,
          maxLength: 2000,
          decoration: const InputDecoration(
            labelText: 'Yorumunuz (isteğe bağlı)',
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _saving || _rating == 0 ? null : _submit,
          child: Text(_saving
              ? 'Kaydediliyor…'
              : widget.existing == null
                  ? 'Gönder'
                  : 'Değerlendirmeyi güncelle'),
        ),
        const SizedBox(height: 10),
        const Text(
          'Yorumunuz, adınız ve soyadınızın baş harfiyle usta profilinde yayınlanır.',
          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
