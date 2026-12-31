import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../king_ai/presentation/king_ai_fab.dart';
import '../data/mechanic_model.dart';
import '../data/mechanic_repository.dart';
import 'mechanic_card.dart';

/// Words that connect a home-screen service shortcut to the specializations
/// mechanics enter in their own profiles.
const _modes = <String, ({String label, List<String> terms})>{
  'bodywork': (label: 'Kaporta & Boya', terms: ['kaporta', 'boya']),
  'tires': (label: 'Lastik', terms: ['lastik', 'jant', 'rot', 'balans']),
  'electrical': (label: 'Oto Elektrik', terms: ['elektr', 'akü']),
  'inspection': (label: 'Ekspertiz', terms: ['ekspertiz', 'kontrol']),
  'maintenance': (
    label: 'Periyodik Bakım',
    terms: ['bakım', 'yağ', 'filtre']
  ),
};

class MechanicsDiscoveryScreen extends StatefulWidget {
  const MechanicsDiscoveryScreen({super.key, this.mode});

  final String? mode;

  @override
  State<MechanicsDiscoveryScreen> createState() =>
      _MechanicsDiscoveryScreenState();
}

class _MechanicsDiscoveryScreenState extends State<MechanicsDiscoveryScreen> {
  final _repository = MechanicRepository();
  final _search = TextEditingController();
  late String? _mode = _modes.containsKey(widget.mode) ? widget.mode : null;
  _Filters _filters = const _Filters();
  MechanicSort _sort = MechanicSort.rating;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<MechanicModel> _apply(List<MechanicModel> all) {
    final terms = _modes[_mode]?.terms.map(foldTurkish);
    return _repository
        .filterAndSort(
          all,
          query: _search.text,
          category: _filters.category,
          minimumRating: _filters.minimumRating,
          openOnly: _filters.openOnly,
          sort: _sort,
        )
        .where((item) =>
            (!_filters.verifiedOnly || item.verified) &&
            (_filters.maximumPrice == null ||
                (item.startingPrice != null &&
                    item.startingPrice! <= _filters.maximumPrice!)) &&
            (terms == null ||
                item.categories.any((tag) =>
                    terms.any((term) => foldTurkish(tag).contains(term)))))
        .toList();
  }

  void _clear() => setState(() {
        _search.clear();
        _mode = null;
        _filters = const _Filters();
      });

  Future<void> _editFilters(List<MechanicModel> all) async {
    final categories = {for (final item in all) ...item.categories}.toList()
      ..sort();
    final result = await showModalBottomSheet<_Filters>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _FilterSheet(initial: _filters, categories: categories),
    );
    if (result != null && mounted) setState(() => _filters = result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Geri',
          onPressed: () => goBack(context),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        title: Text(
          _modes[_mode]?.label ?? 'Usta ve servis keşfet',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        actions: [
          IconButton(
            tooltip: 'Favori ustalar',
            onPressed: () => context.push('/screen/61'),
            icon: const Icon(Icons.favorite_border_rounded),
          ),
        ],
      ),
      floatingActionButton: const KingAiFab(),
      body: AsyncLoader<List<MechanicModel>>(
        load: _repository.fetchMechanics,
        builder: (context, all, _) {
          if (all.isEmpty) {
            return const AppStateView(
              icon: Icons.home_repair_service_outlined,
              title: 'Henüz yayında usta yok',
              description:
                  'Onaylanan ustalar ve servisler burada listelenecek.',
            );
          }
          final results = _apply(all);
          return ListView(
            padding: const EdgeInsets.fromLTRB(
                20, 8, 20, KingAiFab.listBottomPadding),
            children: [
              TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  hintText: 'Usta, işletme, adres veya hizmet ara',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.tune_rounded, size: 18),
                    label: Text(_filters.count == 0
                        ? 'Filtrele'
                        : 'Filtrele (${_filters.count})'),
                    onPressed: () => _editFilters(all),
                  ),
                  for (final option in const {
                    MechanicSort.rating: 'Puan',
                    MechanicSort.reviews: 'Yorum',
                    MechanicSort.price: 'Fiyat',
                  }.entries)
                    ChoiceChip(
                      label: Text(option.value),
                      selected: _sort == option.key,
                      onSelected: (_) => setState(() => _sort = option.key),
                    ),
                  if (_mode != null)
                    InputChip(
                      label: Text(_modes[_mode]!.label),
                      onDeleted: () => setState(() => _mode = null),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (results.isEmpty)
                AppStateView(
                  icon: Icons.search_off_rounded,
                  title: 'Eşleşen servis bulunamadı',
                  description: 'Arama veya filtre ölçütlerini değiştirin.',
                  actionLabel: 'Filtreleri temizle',
                  onAction: _clear,
                )
              else
                for (final mechanic in results)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: MechanicCard(
                      mechanic: mechanic,
                      onTap: () => context.push('/screen/34?id=${mechanic.id}'),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

class _Filters {
  const _Filters({
    this.category,
    this.minimumRating,
    this.maximumPrice,
    this.verifiedOnly = false,
    this.openOnly = false,
  });

  final String? category;
  final double? minimumRating;
  final double? maximumPrice;
  final bool verifiedOnly;
  final bool openOnly;

  int get count => [
        category != null,
        minimumRating != null,
        maximumPrice != null,
        verifiedOnly,
        openOnly,
      ].where((active) => active).length;
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.initial, required this.categories});

  final _Filters initial;
  final List<String> categories;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late String? _category = widget.categories.contains(widget.initial.category)
      ? widget.initial.category
      : null;
  late double _rating = widget.initial.minimumRating ?? 0;
  late bool _verified = widget.initial.verifiedOnly;
  late bool _open = widget.initial.openOnly;
  late final _price = TextEditingController(
      text: widget.initial.maximumPrice?.toStringAsFixed(0) ?? '');
  String? _priceError;

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _price.text.trim();
    final price = text.isEmpty ? null : parsePrice(text);
    if (text.isNotEmpty && price == null) {
      setState(() => _priceError = 'Geçerli bir tutar girin.');
      return;
    }
    Navigator.pop(
      context,
      _Filters(
        category: _category,
        minimumRating: _rating == 0 ? null : _rating,
        maximumPrice: price,
        verifiedOnly: _verified,
        openOnly: _open,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Filtreler',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            DropdownButtonFormField<String?>(
              value: _category,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Uzmanlık'),
              items: [
                const DropdownMenuItem(value: null, child: Text('Tümü')),
                for (final item in widget.categories)
                  DropdownMenuItem(
                      value: item,
                      child: Text(item, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (value) => setState(() => _category = value),
            ),
            const SizedBox(height: 14),
            Text(_rating == 0
                ? 'En düşük puan: farketmez'
                : 'En düşük puan: ${_rating.toStringAsFixed(1)}'),
            Slider(
              value: _rating,
              max: 5,
              divisions: 10,
              onChanged: (value) => setState(() => _rating = value),
            ),
            TextField(
              controller: _price,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'En yüksek başlangıç fiyatı (₺)',
                errorText: _priceError,
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Yalnızca doğrulanmış ustalar'),
              value: _verified,
              onChanged: (value) => setState(() => _verified = value),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Şu an açık olanlar'),
              value: _open,
              onChanged: (value) => setState(() => _open = value),
            ),
            const SizedBox(height: 8),
            FilledButton(onPressed: _submit, child: const Text('Uygula')),
            TextButton(
              onPressed: () => Navigator.pop(context, const _Filters()),
              child: const Text('Temizle'),
            ),
          ],
        ),
      ),
    );
  }
}
