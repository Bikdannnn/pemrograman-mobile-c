import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

/// Model nilai filter pencarian restoran.
class FoodViewFilterSelection {
  final String? distance;
  final String? price;
  final String? hours;

  const FoodViewFilterSelection({
    this.distance,
    this.price,
    this.hours,
  });

  bool get isEmpty => distance == null && price == null && hours == null;

  int get activeCount =>
      (distance != null ? 1 : 0) +
      (price != null ? 1 : 0) +
      (hours != null ? 1 : 0);

  String get summaryLabel {
    final parts = <String>[
      if (distance != null) distance!,
      if (price != null) price!,
      if (hours != null) hours!,
    ];
    return parts.join(', ');
  }
}

/// Komponen Kartu Filter Modern & Interaktif bertema hijau FoodView (`#183A1D`):
/// - Jarak: `<1 km`, `1-2 km`, `2-5 km`, `>5 km`
/// - Harga: `<Rp25.000`, `Rp25.000 - Rp100.000`, `>Rp100.000`
/// - Jam Operasional: `Buka Sekarang`, `24 Jam`
/// - Tombol `Terapkan` hijau tua `#183A1D`
class FoodViewFilterCard extends StatefulWidget {
  final FoodViewFilterSelection initialSelection;
  final ValueChanged<FoodViewFilterSelection> onApply;

  const FoodViewFilterCard({
    super.key,
    this.initialSelection = const FoodViewFilterSelection(),
    required this.onApply,
  });

  @override
  State<FoodViewFilterCard> createState() => _FoodViewFilterCardState();
}

class _FoodViewFilterCardState extends State<FoodViewFilterCard> {
  String? _selectedDistance;
  String? _selectedPrice;
  String? _selectedHours;

  static const List<String> _distances = ['<1 km', '1-2 km', '2-5 km', '>5 km'];
  static const List<String> _prices = [
    '<Rp25.000',
    'Rp25.000 - Rp100.000',
    '>Rp100.000',
  ];
  static const List<String> _hours = ['Buka Sekarang', '24 Jam'];

  @override
  void initState() {
    super.initState();
    _selectedDistance = widget.initialSelection.distance;
    _selectedPrice = widget.initialSelection.price;
    _selectedHours = widget.initialSelection.hours;
  }

  int get _activeCount =>
      (_selectedDistance != null ? 1 : 0) +
      (_selectedPrice != null ? 1 : 0) +
      (_selectedHours != null ? 1 : 0);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 360,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppShadows.floating,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Filter
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.softSage,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.tune_rounded,
                  size: 18,
                  color: AppColors.primaryGreen,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Filter Pencarian',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                    Text(
                      _activeCount > 0
                          ? '$_activeCount filter dipilih'
                          : 'Sesuaikan jarak, harga & jam buka',
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (_activeCount > 0)
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedDistance = null;
                      _selectedPrice = null;
                      _selectedHours = null;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.softSurface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Text(
                      'Reset',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                  ),
                ),
              const SizedBox(width: 4),
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(
                    Icons.close_rounded,
                    size: 19,
                    color: AppColors.textGray,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),
          const Divider(height: 1, color: Color(0xFFECEEE9)),
          const SizedBox(height: 14),

          // Section Jarak
          const _FilterSectionLabel(
            icon: Icons.near_me_rounded,
            label: 'Jarak',
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _distances
                .map(
                  (d) => FoodViewFilterChip(
                    label: d,
                    selected: _selectedDistance == d,
                    onTap: () => setState(
                      () =>
                          _selectedDistance = _selectedDistance == d ? null : d,
                    ),
                  ),
                )
                .toList(),
          ),

          const SizedBox(height: 14),

          // Section Harga
          const _FilterSectionLabel(
            icon: Icons.payments_outlined,
            label: 'Harga',
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _prices
                .map(
                  (p) => FoodViewFilterChip(
                    label: p,
                    selected: _selectedPrice == p,
                    onTap: () => setState(
                      () => _selectedPrice = _selectedPrice == p ? null : p,
                    ),
                  ),
                )
                .toList(),
          ),

          const SizedBox(height: 14),

          // Section Jam Operasional
          const _FilterSectionLabel(
            icon: Icons.access_time_rounded,
            label: 'Jam Operasional',
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _hours
                .map(
                  (h) => FoodViewFilterChip(
                    label: h,
                    selected: _selectedHours == h,
                    onTap: () => setState(
                      () => _selectedHours = _selectedHours == h ? null : h,
                    ),
                  ),
                )
                .toList(),
          ),

          const SizedBox(height: 20),

          // Tombol Terapkan (Hijau Tua Konsisten)
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton(
              onPressed: () {
                widget.onApply(
                  FoodViewFilterSelection(
                    distance: _selectedDistance,
                    price: _selectedPrice,
                    hours: _selectedHours,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              child: Text(
                _activeCount > 0 ? 'Terapkan ($_activeCount)' : 'Terapkan',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterSectionLabel extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FilterSectionLabel({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 13.5, color: AppColors.primaryGreen),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
      ],
    );
  }
}

/// Chip filter modern berbentuk pill (abu lembut `#EFF1ED` vs hijau tua `#183A1D`).
class FoodViewFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const FoodViewFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryGreen : AppColors.softSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? AppColors.primaryGreen
                : AppColors.borderGray.withAlpha(110),
            width: 0.9,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected) ...[
              const Icon(
                Icons.check_rounded,
                size: 13,
                color: Colors.white,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: selected ? Colors.white : AppColors.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
