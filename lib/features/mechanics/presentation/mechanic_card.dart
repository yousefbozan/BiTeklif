import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../data/mechanic_model.dart';

class MechanicCard extends StatelessWidget {
  const MechanicCard({
    super.key,
    required this.mechanic,
    required this.onTap,
    this.trailing,
  });

  final MechanicModel mechanic;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    const muted = TextStyle(color: AppColors.textSecondary, fontSize: 12);
    final reviews = mechanic.reviewCount ?? 0;
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const MechanicIconBox(),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            mechanic.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (mechanic.verified) ...[
                          const SizedBox(width: 4),
                          const Icon(Icons.verified_rounded,
                              size: 16, color: AppColors.blue),
                        ],
                      ],
                    ),
                    if (mechanic.businessName != null)
                      Text(mechanic.businessName!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: muted),
                    if (mechanic.address != null)
                      Text(mechanic.address!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: muted),
                    if (mechanic.categories.isNotEmpty)
                      Text(mechanic.categories.join(' • '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: muted),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      children: [
                        Text(
                          mechanic.rating == null
                              ? 'Henüz değerlendirme yok'
                              : '★ ${mechanic.rating!.toStringAsFixed(1)} ($reviews)',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (mechanic.startingPrice != null)
                          Text(
                            '${formatPrice(mechanic.startingPrice!)} başlangıç',
                            style: muted,
                          ),
                        if (mechanic.isOpen != null)
                          Text(
                            mechanic.isOpen! ? 'Açık' : 'Kapalı',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: mechanic.isOpen!
                                  ? AppColors.success
                                  : const Color(0xFFDC2626),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              trailing ??
                  const Icon(Icons.chevron_right_rounded,
                      color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

class MechanicIconBox extends StatelessWidget {
  const MechanicIconBox({super.key});

  @override
  Widget build(BuildContext context) => Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: const Color(0xFFEAF1FF),
          borderRadius: BorderRadius.circular(15),
        ),
        child: const Icon(Icons.home_repair_service_rounded,
            color: AppColors.blue, size: 28),
      );
}
