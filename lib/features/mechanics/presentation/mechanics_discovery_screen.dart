import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:king_auto/core/theme/app_colors.dart';
import 'package:king_auto/features/quotes/presentation/demo_quote_comparison_screen.dart';
import '../data/mechanic_model.dart';
import '../data/mechanic_repository.dart';
import '../data/service_demo_catalog.dart';

class MechanicsDiscoveryScreen extends StatefulWidget {
  const MechanicsDiscoveryScreen({super.key});

  @override
  State<MechanicsDiscoveryScreen> createState() =>
      _MechanicsDiscoveryScreenState();
}

class _MechanicsDiscoveryScreenState extends State<MechanicsDiscoveryScreen> {
  final _repository = MechanicRepository();
  final _searchController = TextEditingController();
  late Future<List<MechanicModel>> _future;
  String? _category;
  double? _minimumRating;
  double? _maximumDistance;
  RangeValues? _price;
  bool _verifiedOnly = true;
  MechanicSort _sort = MechanicSort.rating;
  String? _serviceMode;
  bool _showInitialMaintenanceFilters = true;
  double? _maintenanceMinPrice;
  double? _maintenanceMaxPrice;

  bool get _maintenance => _serviceMode == 'maintenance';
  String? get _serviceLabel => ServiceDemoCatalog.labels[_serviceMode];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final mode = GoRouterState.of(context).uri.queryParameters['mode'];
    _serviceMode = mode;
  }

  String _normalize(String text) => text.trim().replaceAll('İ', 'i')
      .replaceAll('I', 'ı').toLowerCase().replaceAll('ı', 'i')
      .replaceAll('ş', 's').replaceAll('ğ', 'g').replaceAll('ü', 'u')
      .replaceAll('ö', 'o').replaceAll('ç', 'c');

  bool _matchesCategory(MechanicModel item) {
    final category = _category;
    if (category == null || category.trim().isEmpty) return true;
    final tags = [...item.categories, ...item.services];
    if (!_maintenance) return tags.contains(category);
    return tags.any((tag) => _normalize(tag).contains(_normalize(category)));
  }

  bool _supportsService(MechanicModel item) {
    final terms = ServiceDemoCatalog.tags[_serviceMode];
    if (terms == null) return true;
    final tags = [...item.categories, ...item.services];
    return tags.any((tag) => terms.any((term) =>
        _normalize(tag).contains(_normalize(term))));
  }

  double? _maintenancePrice(MechanicModel item) {
    if (!_repository.isDemoMode) return item.startingPrice;
    return ServiceDemoCatalog.prices[item.id] ?? item.startingPrice;
  }

  bool _matchesMaintenancePrice(MechanicModel item) {
    if (_maintenanceMinPrice == null && _maintenanceMaxPrice == null) return true;
    final price = _maintenancePrice(item);
    return price != null &&
        (_maintenanceMinPrice == null || price >= _maintenanceMinPrice!) &&
        (_maintenanceMaxPrice == null || price <= _maintenanceMaxPrice!);
  }

  void _applyMaintenanceFilters(_MaintenanceFilters value) {
    setState(() {
      _category = value.category;
      _minimumRating = value.rating;
      _maintenanceMinPrice = value.minPrice;
      _maintenanceMaxPrice = value.maxPrice;
      _verifiedOnly = value.verified;
      _maximumDistance = null;
      _showInitialMaintenanceFilters = false;
    });
  }

  Future<void> _editMaintenanceFilters(List<String> categories) async {
    final result = await Navigator.of(context).push<_MaintenanceFilters>(
      MaterialPageRoute<_MaintenanceFilters>(builder: (filterContext) =>
        _MaintenanceFilterPage(
          initial: _MaintenanceFilters(category: _category, rating: _minimumRating,
            minPrice: _maintenanceMinPrice, maxPrice: _maintenanceMaxPrice,
            verified: _verifiedOnly),
          categories: categories,
          onApply: (value) => Navigator.of(filterContext).pop(value),
          onBack: () => Navigator.of(filterContext).pop(),
        )),
    );
    if (!mounted || result == null) return;
    _applyMaintenanceFilters(result);
  }

  @override
  void initState() {
    super.initState();
    _future = _repository.fetchMechanics();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _reload() => setState(() => _future = _repository.fetchMechanics());

  void _clearFilters() => setState(() {
    _searchController.clear();
    _category = null;
    _minimumRating = null;
    _maximumDistance = null;
    _maintenanceMinPrice = null;
    _maintenanceMaxPrice = null;
    _price = null;
    _verifiedOnly = true;
    _sort = MechanicSort.rating;
  });

  String _number(double value) => value.toStringAsFixed(1).replaceAll('.', ',');

  Future<void> _choose<T>(
    String title,
    List<T?> values,
    T? current,
    String Function(T?) label,
    ValueChanged<T?> onSelect,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          children: [
            Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            for (final value in values)
              ListTile(
                title: Text(label(value)),
                trailing: current == value ? const Icon(Icons.check, color: AppColors.blue) : null,
                onTap: () {
                  setState(() => onSelect(value));
                  Navigator.pop(sheetContext);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _choosePrice(List<MechanicModel> all) async {
    var ceiling = 5000.0;
    for (final mechanic in all) {
      final price = _maintenancePrice(mechanic);
      if (price != null && price > ceiling) ceiling = price;
    }
    var draft = _price ?? RangeValues(0, ceiling);
    if (draft.end > ceiling) ceiling = draft.end;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, updateSheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(_repository.isDemoMode ? 'Örnek teklif fiyatı' : 'Başlangıç fiyatı',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                Text('₺${draft.start.round()} - ₺${draft.end.round()}'),
                RangeSlider(
                  values: draft, min: 0, max: ceiling, divisions: 50,
                  labels: RangeLabels('₺${draft.start.round()}', '₺${draft.end.round()}'),
                  onChanged: (value) => updateSheet(() => draft = value),
                ),
                FilledButton(
                  onPressed: () {
                    setState(() => _price = draft);
                    Navigator.pop(sheetContext);
                  },
                  child: const Text('Uygula'),
                ),
                TextButton(
                  onPressed: () {
                    setState(() => _price = null);
                    Navigator.pop(sheetContext);
                  },
                  child: const Text('Fiyat filtresini temizle'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _filterButton(String label, VoidCallback onTap, {bool active = false}) =>
      Material(
        color: active ? const Color(0xFFDCE8FF) : const Color(0xFFEAF0FA),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              children: [
                Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.blue, fontSize: 12))),
                const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: AppColors.blue),
              ],
            ),
          ),
        ),
      );

  void _navigateDemoTab(int index) {
    switch (index) {
      case 0:
        context.go('/');
        break;
      case 1:
        break;
      case 2:
        context.go('/screen/26');
        break;
      case 3:
        context.go('/screen/21');
        break;
      case 4:
        context.go('/screen/32');
        break;
    }
  }

  void _openDemoQuotes(List<MechanicModel> mechanics) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (quoteContext) => DemoQuoteComparisonScreen(
          mechanicIds: mechanics.map((mechanic) => mechanic.id).toSet(),
          serviceCategory: _serviceLabel ?? 'Periyodik Bakım',
          onNavigate: (index) {
            Navigator.of(quoteContext).pop();
            if (mounted) _navigateDemoTab(index);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_maintenance && _showInitialMaintenanceFilters) {
      return _MaintenanceFilterPage(
        initial: const _MaintenanceFilters(),
        categories: const [],
        onApply: _applyMaintenanceFilters,
        onBack: () => context.canPop() ? context.pop() : context.go('/'),
      );
    }
    return Scaffold(
    backgroundColor: AppColors.surface,
    appBar: AppBar(
      leading: IconButton(
        tooltip: 'Geri',
        onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
      ),
      titleSpacing: 0,
      title: const Text('Güvenilir ustaları keşfet',
        style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
      actions: [
        IconButton(
          tooltip: 'Favoriler',
          onPressed: () => context.push('/screen/61'),
          icon: const Icon(Icons.favorite_border_rounded),
        ),
      ],
    ),
    bottomNavigationBar: _repository.isDemoMode
        ? DemoMechanicNavigation(onSelected: _navigateDemoTab)
        : null,
    body: SafeArea(
      top: false,
      child: FutureBuilder<List<MechanicModel>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: _StateView(title: 'Ustalar yüklenemedi',
              message: snapshot.error.toString(), action: 'Tekrar dene', onTap: _reload));
          }
          final loaded = snapshot.data ?? const <MechanicModel>[];
          final all = loaded.where(_supportsService).toList();
          final terms = ServiceDemoCatalog.tags[_serviceMode];
          final categories = all.expand((item) => [...item.categories, ...item.services])
              .where((tag) => _maintenance || terms == null || terms.any((term) =>
                  _normalize(tag).contains(_normalize(term))))
              .toSet().toList()..sort();
          final mechanics = _repository.filterAndSort(
            all, query: _searchController.text, minimumRating: _minimumRating, sort: _sort,
          ).where((item) {
            final price = _maintenancePrice(item);
            final distance = item.distanceKm;
            return (!_verifiedOnly || item.verified) &&
                _matchesCategory(item) &&
                (!_maintenance || _matchesMaintenancePrice(item)) &&
                (_maximumDistance == null || (distance != null && distance <= _maximumDistance!)) &&
                (_price == null || (price != null && price >= _price!.start && price <= _price!.end));
          }).toList();
          final hasFilters = _searchController.text.isNotEmpty || _category != null ||
              _minimumRating != null || _maximumDistance != null || _price != null ||
              !_verifiedOnly || _sort != MechanicSort.rating ||
              _maintenanceMinPrice != null || _maintenanceMaxPrice != null;
          return RefreshIndicator(
            onRefresh: () async {
              _reload();
              try { await _future; } catch (_) { /* FutureBuilder shows the error. */ }
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
              children: [
                Text(_repository.isDemoMode
                    ? 'Maslak, İstanbul · Demo veriler'
                    : 'Size uygun servisleri bulun',
                    style: const TextStyle(color: AppColors.textSecondary)),
                if (_serviceLabel != null) ...[
                  const SizedBox(height: 6),
                  Text(_serviceLabel!, style: const TextStyle(
                    color: AppColors.blue, fontWeight: FontWeight.w700)),
                ],
                if (_repository.isDemoMode) ...[
                  const SizedBox(height: 5),
                  const Text('İşletme bilgileri, puanlar ve müsaitlik örnektir.',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                ],
                const SizedBox(height: 18),
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: _serviceLabel ?? 'Servis veya hizmet ara',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _searchController.text.isEmpty ? null : IconButton(
                      tooltip: 'Aramayı temizle',
                      onPressed: () => setState(() => _searchController.clear()),
                      icon: const Icon(Icons.close),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (_maintenance) ...[
                  Row(children: [
                    Expanded(child: _filterButton(
                      _minimumRating == null ? 'Puan' : '${_number(_minimumRating!)}+',
                      () => _editMaintenanceFilters(categories), active: _minimumRating != null)),
                    const SizedBox(width: 8),
                    Expanded(child: _filterButton(_category ?? 'Hizmet',
                      () => _editMaintenanceFilters(categories), active: _category != null)),
                  ]),
                  Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    TextButton(onPressed: () => _editMaintenanceFilters(categories),
                      child: Text(_maintenanceMinPrice == null && _maintenanceMaxPrice == null
                          ? '₺ Fiyat aralığı' : '₺ ${_maintenanceMinPrice?.toStringAsFixed(0) ?? "0"} – ${_maintenanceMaxPrice?.toStringAsFixed(0) ?? "Sınırsız"}')),
                    FilterChip(label: const Text('Doğrulanmış işletmeler', style: TextStyle(fontSize: 11)),
                      selected: _verifiedOnly, onSelected: (value) => setState(() => _verifiedOnly = value)),
                  ]),
                  OutlinedButton.icon(onPressed: () => _editMaintenanceFilters(categories),
                    icon: const Icon(Icons.tune_rounded), label: const Text('Filtreleri düzenle')),
                ] else ...[
                Row(children: [
                  Expanded(child: _filterButton(
                    _maximumDistance == null ? 'Mesafe' : '≤ ${_maximumDistance!.round()} km',
                    () => _choose<double>('Mesafe', [null, 3, 5, 10, 20],
                      _maximumDistance, (v) => v == null ? 'Tüm mesafeler' : '${v.round()} km ve altı',
                      (v) { _maximumDistance = v; _sort = v == null ? MechanicSort.rating : MechanicSort.distance; }),
                    active: _maximumDistance != null,
                  )),
                  const SizedBox(width: 8),
                  Expanded(child: _filterButton(
                    _minimumRating == null ? 'Puan' : '${_number(_minimumRating!)}+',
                    () => _choose<double>('Minimum puan', [null, 4, 4.5, 4.8],
                      _minimumRating, (v) => v == null ? 'Tüm puanlar' : '${_number(v)} ve üzeri',
                      (v) { _minimumRating = v; _sort = MechanicSort.rating; }),
                    active: _minimumRating != null,
                  )),
                  const SizedBox(width: 8),
                  Expanded(child: _filterButton(
                    _category ?? 'Hizmet',
                    () => _choose<String>('Hizmet', [null, ...categories], _category,
                      (v) => v ?? 'Tüm hizmetler', (v) => _category = v),
                    active: _category != null,
                  )),
                ]),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: () => _choosePrice(all),
                      child: Text(_price == null ? '₺ Fiyat aralığı'
                          : '₺${_price!.start.round()} - ${_price!.end.round()}'),
                    ),
                    FilterChip(
                      label: const Text('Doğrulanmış işletmeler', style: TextStyle(fontSize: 11)),
                      selected: _verifiedOnly,
                      selectedColor: const Color(0xFFE5F6EA),
                      checkmarkColor: AppColors.success,
                      onSelected: (value) => setState(() => _verifiedOnly = value),
                    ),
                  ],
                ),
                ],
                const SizedBox(height: 12),
                Row(children: [
                  const Expanded(child: Text('En iyi eşleşmeler' ,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textPrimary))),
                  if (hasFilters) TextButton(onPressed: _clearFilters, child: const Text('Temizle')),
                ]),
                const SizedBox(height: 12),
                if (mechanics.isEmpty)
                  _StateView(title: 'Uygun servis bulunamadı',
                    message: 'Aramanızı veya filtrelerinizi değiştirin.',
                    action: 'Filtreleri temizle', onTap: _clearFilters),
                for (final mechanic in mechanics)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _DiscoveryCard(
                      mechanic: mechanic,
                      demo: _repository.isDemoMode,
                      maintenancePrice: _serviceLabel != null ? _maintenancePrice(mechanic) : null,
                      serviceLabel: _serviceLabel,
                      onTap: () => context.push('/screen/34', extra: mechanic),
                    ),
                  ),
                if (_repository.isDemoMode && mechanics.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  FilledButton(
                    onPressed: () => _openDemoQuotes(mechanics),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFEAF0FA),
                      foregroundColor: AppColors.blue,
                      minimumSize: const Size.fromHeight(54),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text('Teklifleri karşılaştır',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    ),
  );
  }
}

class _DiscoveryCard extends StatelessWidget {
  const _DiscoveryCard({required this.mechanic, required this.demo, required this.onTap, this.maintenancePrice, this.serviceLabel});
  final double? maintenancePrice;
  final String? serviceLabel;
  final MechanicModel mechanic;
  final bool demo;
  final VoidCallback onTap;

  String _decimal(double value) => value.toStringAsFixed(1).replaceAll('.', ',');

  @override
  Widget build(BuildContext context) {
    final rating = mechanic.rating;
    final distance = mechanic.distanceKm;
    final demoTime = switch (mechanic.id) {
      'demo-maslak' => 'Bugün 14.30',
      'demo-istinye' => 'Yarın 09.00',
      'demo-ayazaga' => 'Bugün 16.00',
      _ => '',
    };
    final availability = demo ? demoTime : mechanic.isOpen == null
        ? '' : mechanic.isOpen! ? 'Açık' : 'Kapalı';
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                MechanicImageBox(url: mechanic.logoUrl ?? mechanic.coverUrl,
                    icon: Icons.home_repair_service_rounded),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(mechanic.name, style: const TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.textPrimary)),
                  const SizedBox(height: 6),
                  if (rating != null) Text(
                    '★ ${_decimal(rating)} · ${mechanic.reviewCount ?? 0} yorum',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                  const SizedBox(height: 5),
                  Text(demo && serviceLabel != null
                    ? serviceLabel!
                    : mechanic.categories.join(' · '),
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ])),
              ]),
              if (maintenancePrice != null) ...[
                const SizedBox(height: 8),
                Text('${demo ? "Örnek teklif" : "Başlangıç fiyatı"}: ${maintenancePrice!.toStringAsFixed(0)} ₺',
                  style: const TextStyle(color: AppColors.blue, fontWeight: FontWeight.w700)),
              ],
              const SizedBox(height: 14),
              Row(children: [
                Expanded(child: Text([
                  if (distance != null) '${_decimal(distance)} km',
                  if (availability.isNotEmpty) availability,
                ].join(' · '), style: TextStyle(
                  color: !demo && mechanic.isOpen == false ? AppColors.textSecondary : AppColors.success,
                  fontSize: 12, fontWeight: FontWeight.w500))),
                TextButton(
                  onPressed: onTap,
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('Profili Gör'), SizedBox(width: 6), Icon(Icons.arrow_forward, size: 16),
                  ]),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

class MechanicCard extends StatelessWidget {
  const MechanicCard({super.key, required this.mechanic, required this.onTap});
  final MechanicModel mechanic; final VoidCallback onTap;
  @override Widget build(BuildContext context) => Card(child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(18), child: Padding(padding: const EdgeInsets.all(14), child: Row(children: [
    MechanicImageBox(url: mechanic.logoUrl, icon: Icons.home_repair_service_rounded), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Expanded(child: Text(mechanic.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.textPrimary))), if (mechanic.verified) const Icon(Icons.verified_rounded, size: 16, color: AppColors.blue)]), const SizedBox(height: 6), Text(mechanic.categories.join(' • '), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)), const SizedBox(height: 8), Wrap(spacing: 10, children: [if (mechanic.rating != null) Text('★ ${mechanic.rating!.toStringAsFixed(1)} (${mechanic.reviewCount ?? 0})', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary)), if (mechanic.distanceKm != null) Text('${mechanic.distanceKm!.toStringAsFixed(1)} km', style: const TextStyle(color: AppColors.textSecondary)), if (mechanic.isOpen != null) Text(mechanic.isOpen! ? 'Açık' : 'Kapalı', style: TextStyle(color: mechanic.isOpen! ? AppColors.success : Colors.red, fontWeight: FontWeight.w700))])])), const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary)]))));
}

class MechanicImageBox extends StatelessWidget { const MechanicImageBox({super.key, this.url, required this.icon}); final String? url; final IconData icon; @override Widget build(BuildContext context) => Container(width: 62, height: 62, decoration: BoxDecoration(color: const Color(0xFFEAF1FF), borderRadius: BorderRadius.circular(15)), child: url == null ? Icon(icon, color: AppColors.blue, size: 30) : ClipRRect(borderRadius: BorderRadius.circular(15), child: Image.network(url!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Icon(icon, color: AppColors.blue)))); }   
class _StateView extends StatelessWidget { const _StateView({required this.title, required this.message, required this.action, this.onTap}); final String title; final String message; final String? action; final VoidCallback? onTap; @override Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical: 50), child: Column(children: [const Icon(Icons.search_off_rounded, size: 52, color: AppColors.blue), const SizedBox(height: 14), Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)), const SizedBox(height: 8), Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)), if (action != null) ...[const SizedBox(height: 16), OutlinedButton(onPressed: onTap, child: Text(action!))]])); }

class _MaintenanceFilters {
  const _MaintenanceFilters({this.category, this.rating, this.minPrice,
    this.maxPrice, this.verified = true});
  final String? category;
  final double? rating;
  final double? minPrice;
  final double? maxPrice;
  final bool verified;
}

class _MaintenanceFilterPage extends StatefulWidget {
  const _MaintenanceFilterPage({required this.initial, required this.categories,
    required this.onApply, required this.onBack});
  final _MaintenanceFilters initial;
  final List<String> categories;
  final ValueChanged<_MaintenanceFilters> onApply;
  final VoidCallback onBack;

  @override
  State<_MaintenanceFilterPage> createState() => _MaintenanceFilterPageState();
}

class _MaintenanceFilterPageState extends State<_MaintenanceFilterPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _rating;
  late final TextEditingController _category;
  late final TextEditingController _min;
  late final TextEditingController _max;
  late bool _verified;
  bool _showMoreCategories = false;

  String _display(double? value) => value == null ? '' :
      (value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toString().replaceAll('.', ','));

  @override
  void initState() {
    super.initState();
    _rating = TextEditingController(text: _display(widget.initial.rating));
    _category = TextEditingController(text: widget.initial.category ?? '');
    _min = TextEditingController(text: _display(widget.initial.minPrice));
    _max = TextEditingController(text: _display(widget.initial.maxPrice));
    _verified = widget.initial.verified;
  }

  @override
  void dispose() {
    _rating.dispose();
    _category.dispose();
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  double? _parse(String value) => double.tryParse(value.trim().replaceAll(',', '.'));

  String? _validateNumber(String? value, {bool rating = false}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final number = _parse(text);
    if (!RegExp(r'^\d+(?:[.,]\d+)?$').hasMatch(text) || number == null || !number.isFinite || number < 0) {
      return 'Geçerli bir sayı girin.';
    }
    if (rating && number > 5) return 'Puan 0 ile 5 arasında olmalı.';
    return null;
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    final category = _category.text.trim();
    widget.onApply(_MaintenanceFilters(
      category: category.isEmpty || category.toLowerCase() == 'tümü' ? null : category,
      rating: _parse(_rating.text), minPrice: _parse(_min.text),
      maxPrice: _parse(_max.text), verified: _verified,
    ));
  }

  void _reset() => setState(() {
    _rating.clear(); _category.clear(); _min.clear(); _max.clear();
    _verified = true;
  });

  Widget _section(String title, List<Widget> children) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(20)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(title, style: const TextStyle(fontSize: 17, color: AppColors.textPrimary, fontWeight: FontWeight.w800)),
      const SizedBox(height: 12),
      ...children,
    ]),
  );

  Widget _chip(String label, bool selected, VoidCallback onTap) => ChoiceChip(
    label: Text(label), selected: selected, showCheckmark: false,
    backgroundColor: const Color(0xFFEAF0FA), selectedColor: const Color(0xFFD5E4FF),
    labelStyle: TextStyle(color: AppColors.blue, fontWeight: selected ? FontWeight.w800 : FontWeight.w500),
    side: BorderSide(color: selected ? AppColors.blue : Colors.transparent),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    onSelected: (_) => onTap(),
  );

  Widget _numberField(TextEditingController controller, String label, {bool rating = false, bool maximum = false}) => TextFormField(
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(labelText: label, hintText: rating ? 'Örn. 4,6' : 'Tümü',
      suffixText: rating ? '/ 5' : '₺', errorMaxLines: 2),
    onChanged: (_) => setState(() {}),
    validator: (text) {
      final error = _validateNumber(text, rating: rating);
      if (error != null) return error;
      final minimum = _parse(_min.text);
      final upper = _parse(_max.text);
      if (maximum && minimum != null && upper != null && upper < minimum) {
        return 'En az fiyatın altında olamaz.';
      }
      return null;
    },
  );

  void _setPrice(double? min, double? max) => setState(() {
    _min.text = _display(min); _max.text = _display(max);
  });

  @override
  Widget build(BuildContext context) {
    final categories = <String>{'Mekanik', 'Bakım', 'Fren', 'Lastik', ...widget.categories};
    final visibleCategories = _showMoreCategories ? categories : categories.take(2);
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        leading: IconButton(tooltip: 'Geri', onPressed: widget.onBack,
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20)),
        title: const Text('Periyodik Bakım', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [TextButton(onPressed: _reset, child: const Text('Temizle'))],
      ),
      body: SafeArea(top: false, child: Form(key: _formKey, child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          const Text('Size uygun ustayı bulun.', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
          const SizedBox(height: 6),
          const Text('Değerleri yazın veya hazır seçeneklere dokunun.', style: TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 18),
          _section('En düşük puan', [
            _numberField(_rating, 'Minimum puan', rating: true),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 4, children: [
              _chip('Tümü', _rating.text.isEmpty, () => setState(_rating.clear)),
              for (final value in [4.0, 4.5, 4.8])
                _chip('${value.toStringAsFixed(1).replaceAll('.', ',')}+', _parse(_rating.text) == value,
                  () => setState(() => _rating.text = _display(value))),
            ]),
          ]),
          _section('Hizmet kategorisi', [
            TextFormField(controller: _category,
              decoration: const InputDecoration(labelText: 'Hizmet ara veya seç', hintText: 'Örn. Mekanik',
                prefixIcon: Icon(Icons.search_rounded)),
              onChanged: (_) => setState(() => _showMoreCategories = true),
              onTap: () => setState(() => _showMoreCategories = true)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 4, children: [
              _chip('Tümü', _category.text.trim().isEmpty, () => setState(_category.clear)),
              for (final category in visibleCategories)
                _chip(category, _category.text.trim().toLowerCase() == category.toLowerCase(),
                  () => setState(() => _category.text = category)),
              if (!_showMoreCategories) _chip('Diğerleri', false, () => setState(() => _showMoreCategories = true)),
            ]),
          ]),
          _section('Fiyat aralığı', [
            _numberField(_min, 'En düşük fiyat'),
            const SizedBox(height: 10),
            _numberField(_max, 'En yüksek fiyat', maximum: true),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 4, children: [
              _chip('Tümü', _min.text.isEmpty && _max.text.isEmpty, () => _setPrice(null, null)),
              _chip('4.000 ₺ ve altı', _parse(_min.text) == null && _parse(_max.text) == 4000, () => _setPrice(null, 4000)),
              _chip('4.000–4.500 ₺', _parse(_min.text) == 4000 && _parse(_max.text) == 4500, () => _setPrice(4000, 4500)),
              _chip('4.500 ₺ ve üzeri', _parse(_min.text) == 4500 && _parse(_max.text) == null, () => _setPrice(4500, null)),
            ]),
            const SizedBox(height: 6),
            const Text('Boş bırakılan alt veya üst sınır uygulanmaz.', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          ]),
          CheckboxListTile(contentPadding: EdgeInsets.zero, controlAffinity: ListTileControlAffinity.leading,
            activeColor: AppColors.success, value: _verified,
            title: const Text('Yalnızca doğrulanmış işletmeler', style: TextStyle(color: AppColors.success)),
            onChanged: (value) => setState(() => _verified = value ?? false)),
          const SizedBox(height: 18),
          FilledButton(onPressed: _submit, style: FilledButton.styleFrom(
            backgroundColor: AppColors.blue, foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(54), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
            child: const Text('Sonuçları göster', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
        ],
      ))),
    );
  }
}
