import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_state_view.dart';
import '../data/service_request_model.dart';
import '../data/service_request_repository.dart';

/// Lists the active `service_categories`; picking one starts a request.
class ServiceSelectionScreen extends StatefulWidget {
  const ServiceSelectionScreen({super.key});

  @override
  State<ServiceSelectionScreen> createState() => _ServiceSelectionScreenState();
}

class _ServiceSelectionScreenState extends State<ServiceSelectionScreen> {
  final _repository = ServiceRequestRepository();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Geri',
          onPressed: () => goBack(context),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        title: const Text('Hizmet seçin',
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: AsyncLoader<List<ServiceCategory>>(
        load: _repository.fetchCategories,
        builder: (context, categories, _) {
          if (categories.isEmpty) {
            return const AppStateView(
              icon: Icons.category_outlined,
              title: 'Hizmet kategorisi bulunamadı',
              description: 'Şu anda talep açılabilecek bir hizmet yok.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: categories.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final item = categories[index];
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.handyman_outlined,
                      color: AppColors.blue),
                  title: Text(item.name,
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: (item.description ?? '').isEmpty
                      ? null
                      : Text(item.description!),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/screen/09?category=${item.id}'),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
