import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/constants/weather_codes.dart';
import '../../core/error/app_error.dart';
import '../../core/utils/weather_formatter.dart';
import '../../domain/entities/location_and_settings.dart';
import '../../services/location/location_service.dart';
import '../providers/app_providers.dart';
import '../widgets/app_chrome_widgets.dart';
import '../widgets/weather_art_icon.dart';

class LocationScreen extends ConsumerStatefulWidget {
  final VoidCallback onOpenDashboard;

  const LocationScreen({super.key, required this.onOpenDashboard});

  @override
  ConsumerState<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends ConsumerState<LocationScreen> {
  String? _districtFilter = 'Bukit Kecil';
  RegionLocation? _previewLocation;
  List<RegionLocation>? _asyncDistrictRegions;
  double _zoomLevel = 1.0;
  bool _isDetectingGps = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _loadDistrictRegions(_districtFilter));
  }

  Future<void> _loadDistrictRegions(String? district) async {
    final rows = await ref
        .read(locationServiceProvider)
        .searchRegionsAsync(districtFilter: district);
    if (!mounted || district != _districtFilter) return;
    setState(() => _asyncDistrictRegions = rows);
  }

  @override
  Widget build(BuildContext context) {
    final activeAsync = ref.watch(activeLocationProvider);
    final locationService = ref.read(locationServiceProvider);
    final settings =
        ref.watch(userSettingsProvider).value ?? const UserSettings();
    final favorites = ref.watch(favoritesProvider).value ?? const [];

    final activeLocation =
        activeAsync.value ?? LocationService.bundledRegions.first;
    final selected = _previewLocation ?? activeLocation;

    final displayedRegions =
        _asyncDistrictRegions ??
        locationService.searchRegions(districtFilter: _districtFilter);

    final isAlreadyFavorite = favorites.any((f) => f.adm4 == selected.adm4);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. BARIS CHIP FILTER: GPS | Semua Wilayah | Kec. Bukit Kecil
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _GpsActionChip(
                  isLoading: _isDetectingGps,
                  onTap: _handleGpsDetect,
                ),
                const SizedBox(width: 8),
                _FilterPillChip(
                  label: 'Semua Wilayah',
                  isSelected: _districtFilter == null,
                  enableGlow: settings.atmosphericGlowEnabled,
                  onTap: () {
                    setState(() {
                      _districtFilter = null;
                      _asyncDistrictRegions = null;
                    });
                    _loadDistrictRegions(null);
                  },
                ),
                const SizedBox(width: 8),
                _FilterPillChip(
                  label: 'Kec. ${_districtFilter ?? selected.district}',
                  showDot: true,
                  isSelected: _districtFilter != null,
                  enableGlow: settings.atmosphericGlowEnabled,
                  onTap: () => _showDistrictPicker(
                    context,
                    locationService.availableDistricts,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // 2. KANVAS PETA WILAYAH BMKG INTERAKTIF
          Container(
            height: 295,
            width: double.infinity,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: const Color(0xFF151823),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: FigmaColors.borderSubtle),
            ),
            child: Stack(
              children: [
                // Background Vector Map + River + Contours
                Positioned.fill(
                  child: CustomPaint(
                    painter: _WilayahMapPainter(
                      zoomLevel: _zoomLevel,
                      enableGlow: settings.atmosphericGlowEnabled,
                    ),
                  ),
                ),

                // Marker Kelurahan Lain di Kecamatan Terpilih
                ..._buildOtherRegionPins(displayedRegions, selected),

                // Pin Utama Tengah dengan Glow Ungu-Pink ("• 24 Ilir | ☀️ 29°C")
                Center(
                  child: Transform.scale(
                    scale: 0.92 + (_zoomLevel - 1.0) * 0.12,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: FigmaColors.surfaceElevated.withValues(
                              alpha: 0.95,
                            ),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: FigmaColors.neonPink.withValues(
                                alpha: 0.7,
                              ),
                              width: 1.3,
                            ),
                            boxShadow: settings.atmosphericGlowEnabled
                                ? [
                                    BoxShadow(
                                      color: FigmaColors.neonPink.withValues(
                                        alpha: 0.45,
                                      ),
                                      blurRadius: 22,
                                      spreadRadius: 2,
                                    ),
                                  ]
                                : null,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: FigmaColors.neonPink,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                selected.village,
                                style: const TextStyle(
                                  color: FigmaColors.textPrimary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Container(
                                height: 14,
                                width: 1,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                color: FigmaColors.borderSubtle,
                              ),
                              WeatherArtIcon.fromCode(
                                weatherCode: selected.cachedWeatherCode ?? 1,
                                size: 20,
                                enableGlow: settings.atmosphericGlowEnabled,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                WeatherFormatter.formatTempWithUnit(
                                  selected.cachedTempC ?? 29,
                                  settings.temperatureUnit,
                                ),
                                style: const TextStyle(
                                  color: FigmaColors.textPrimary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: FigmaColors.neonPink,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Badge Kiri Atas: "• PETA WILAYAH BMKG"
                Positioned(
                  top: 14,
                  left: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: FigmaColors.bgDark.withValues(alpha: 0.78),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: FigmaColors.borderSubtle),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: FigmaColors.cyanAccent,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 7),
                        const Text(
                          'PETA WILAYAH BMKG',
                          style: TextStyle(
                            color: FigmaColors.textPrimary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Tombol Kontrol Kanan Atas: +, -, Reset Focus
                Positioned(
                  top: 14,
                  right: 14,
                  child: Column(
                    children: [
                      _MapZoomButton(
                        icon: Icons.add_rounded,
                        onTap: () => setState(() {
                          _zoomLevel = (_zoomLevel + 0.2).clamp(0.8, 1.8);
                        }),
                      ),
                      const SizedBox(height: 8),
                      _MapZoomButton(
                        icon: Icons.remove_rounded,
                        onTap: () => setState(() {
                          _zoomLevel = (_zoomLevel - 0.2).clamp(0.8, 1.8);
                        }),
                      ),
                      const SizedBox(height: 8),
                      _MapZoomButton(
                        icon: Icons.center_focus_weak_rounded,
                        iconColor: FigmaColors.cyanAccent,
                        onTap: () => setState(() {
                          _zoomLevel = 1.0;
                        }),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // 3. KARTU WILAYAH TERPILIH
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: FigmaColors.surfaceDark,
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: FigmaColors.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text(
                                'WILAYAH TERPILIH',
                                style: TextStyle(
                                  color: FigmaColors.cyanAccent,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () async {
                                  if (isAlreadyFavorite) {
                                    await ref
                                        .read(favoritesProvider.notifier)
                                        .removeFavorite(selected.adm4);
                                  } else {
                                    await ref
                                        .read(favoritesProvider.notifier)
                                        .addFavorite(selected);
                                  }
                                },
                                child: Icon(
                                  isAlreadyFavorite
                                      ? Icons.bookmark_rounded
                                      : Icons.bookmark_border_rounded,
                                  color: isAlreadyFavorite
                                      ? FigmaColors.neonPink
                                      : FigmaColors.textSecondary,
                                  size: 16,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Kelurahan ${selected.village}',
                            style: const TextStyle(
                              color: FigmaColors.textPrimary,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${selected.district}, ${selected.shortCityName}',
                            style: const TextStyle(
                              color: FigmaColors.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            WeatherArtIcon.fromCode(
                              weatherCode: selected.cachedWeatherCode ?? 1,
                              size: 28,
                              enableGlow: settings.atmosphericGlowEnabled,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${WeatherFormatter.formatTempValue(selected.cachedTempC ?? 29, settings.temperatureUnit)}°',
                              style: const TextStyle(
                                color: FigmaColors.textPrimary,
                                fontSize: 26,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          WeatherCodeMapper.getDescription(
                            selected.cachedWeatherCode ?? 1,
                          ),
                          style: const TextStyle(
                            color: FigmaColors.textSecondary,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // 3 Kotak Metrik Sejajar: KELEMBAPAN | ANGIN | AWAN
                Row(
                  children: [
                    Expanded(
                      child: _SelectedRegionMetricBox(
                        icon: Icons.water_drop_outlined,
                        iconColor: FigmaColors.cyanAccent,
                        title: 'KELEMBAPAN',
                        mainValue: '${selected.cachedHumidity ?? 78}%',
                        subLabel: WeatherFormatter.humidityLabel(
                          selected.cachedHumidity ?? 78,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _SelectedRegionMetricBox(
                        icon: Icons.air_rounded,
                        iconColor: FigmaColors.neonPink,
                        title: 'ANGIN',
                        mainValue: WeatherFormatter.formatWindSpeed(
                          selected.cachedWindSpeedKmh ?? 18,
                          settings.windSpeedUnit,
                        ),
                        subLabel: 'Barat Daya',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _SelectedRegionMetricBox(
                        icon: Icons.cloud_outlined,
                        iconColor: FigmaColors.amberAccent,
                        title: 'AWAN',
                        mainValue: '${selected.cachedCloudCoverPct ?? 65}%',
                        subLabel: (selected.cachedCloudCoverPct ?? 65) > 60
                            ? 'Berawan'
                            : 'Cerah',
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // CTA Gradient Button: "Buka Dashboard Cuaca ->"
                GestureDetector(
                  onTap: () async {
                    await ref
                        .read(activeLocationProvider.notifier)
                        .setLocation(selected);
                    widget.onOpenDashboard();
                  },
                  child: Container(
                    width: double.infinity,
                    height: 50,
                    decoration: BoxDecoration(
                      gradient: FigmaColors.primaryPillGradient,
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: settings.atmosphericGlowEnabled
                          ? [
                              BoxShadow(
                                color: FigmaColors.neonPink.withValues(
                                  alpha: 0.4,
                                ),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ]
                          : null,
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Buka Dashboard Cuaca',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(
                          Icons.arrow_forward_rounded,
                          color: Colors.white,
                          size: 19,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildOtherRegionPins(
    List<RegionLocation> regions,
    RegionLocation selected,
  ) {
    final others = regions
        .where((r) => r.adm4 != selected.adm4)
        .take(4)
        .toList();
    const offsets = [
      Alignment(-0.62, -0.35),
      Alignment(0.58, 0.35),
      Alignment(-0.55, 0.55),
      Alignment(0.45, -0.45),
    ];

    return List.generate(others.length, (idx) {
      final item = others[idx];
      return Align(
        alignment: offsets[idx % offsets.length],
        child: GestureDetector(
          onTap: () => setState(() => _previewLocation = item),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: FigmaColors.surfaceDark.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: FigmaColors.borderSubtle),
            ),
            child: Text(
              item.village,
              style: const TextStyle(
                color: FigmaColors.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      );
    });
  }

  Future<void> _handleGpsDetect() async {
    setState(() => _isDetectingGps = true);
    try {
      await ref.read(activeLocationProvider.notifier).detectViaGps();
      final updated = ref.read(activeLocationProvider).value;
      if (updated != null && mounted) {
        setState(() {
          _previewLocation = updated;
          _districtFilter = updated.district;
          _asyncDistrictRegions = null;
        });
        await _loadDistrictRegions(updated.district);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Lokasi terdeteksi: ${updated.village}, ${updated.shortCityName} (${updated.adm4})',
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } on AppError catch (e) {
      if (mounted) {
        SnackBarAction? action;
        if (e.type == AppErrorType.locationServiceDisabled) {
          action = SnackBarAction(
            label: 'Nyalakan GPS',
            onPressed: () {
              Geolocator.openLocationSettings();
            },
          );
        } else if (e.type == AppErrorType.locationPermissionPermanentlyDenied) {
          action = SnackBarAction(
            label: 'Pengaturan',
            onPressed: () {
              openAppSettings();
            },
          );
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            action: action,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isDetectingGps = false);
      }
    }
  }

  void _showDistrictPicker(BuildContext context, List<String> districts) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: FigmaColors.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pilih Kecamatan',
                style: TextStyle(
                  color: FigmaColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: districts.map((d) {
                  final active = _districtFilter == d;
                  return ChoiceChip(
                    label: Text('Kec. $d'),
                    selected: active,
                    selectedColor: FigmaColors.neonPink,
                    backgroundColor: FigmaColors.surfaceElevated,
                    labelStyle: TextStyle(
                      color: active ? Colors.white : FigmaColors.textPrimary,
                      fontSize: 12.5,
                    ),
                    onSelected: (_) {
                      final firstInDistrict = LocationService.bundledRegions
                          .where((r) => r.district == d)
                          .firstOrNull;
                      setState(() {
                        _districtFilter = d;
                        _asyncDistrictRegions = null;
                        if (firstInDistrict != null) {
                          _previewLocation = firstInDistrict;
                        }
                      });
                      _loadDistrictRegions(d);
                      Navigator.of(ctx).pop();
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _GpsActionChip extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onTap;

  const _GpsActionChip({required this.isLoading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: FigmaColors.surfaceDark,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: FigmaColors.borderSubtle),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isLoading)
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: FigmaColors.cyanAccent,
                ),
              )
            else
              const Icon(
                Icons.my_location_rounded,
                color: FigmaColors.cyanAccent,
                size: 15,
              ),
            const SizedBox(width: 6),
            const Text(
              'GPS',
              style: TextStyle(
                color: FigmaColors.textPrimary,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterPillChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final bool showDot;
  final bool enableGlow;
  final VoidCallback onTap;

  const _FilterPillChip({
    required this.label,
    required this.isSelected,
    this.showDot = false,
    required this.enableGlow,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: isSelected ? null : FigmaColors.surfaceDark,
          gradient: isSelected ? FigmaColors.primaryPillGradient : null,
          borderRadius: BorderRadius.circular(22),
          border: isSelected
              ? null
              : Border.all(color: FigmaColors.borderSubtle),
          boxShadow: isSelected && enableGlow
              ? [
                  BoxShadow(
                    color: FigmaColors.neonPink.withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showDot && isSelected) ...[
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : FigmaColors.textSecondary,
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapZoomButton extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;

  const _MapZoomButton({
    required this.icon,
    this.iconColor = FigmaColors.textPrimary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: FigmaColors.surfaceDark.withValues(alpha: 0.9),
          shape: BoxShape.circle,
          border: Border.all(color: FigmaColors.borderSubtle),
        ),
        child: Icon(icon, color: iconColor, size: 18),
      ),
    );
  }
}

class _SelectedRegionMetricBox extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String mainValue;
  final String subLabel;

  const _SelectedRegionMetricBox({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.mainValue,
    required this.subLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: FigmaColors.bgDark.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: FigmaColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 14),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: FigmaColors.textSecondary,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            mainValue,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: FigmaColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: FigmaColors.textSecondary,
              fontSize: 10.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _WilayahMapPainter extends CustomPainter {
  final double zoomLevel;
  final bool enableGlow;

  _WilayahMapPainter({required this.zoomLevel, required this.enableGlow});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(zoomLevel);
    canvas.translate(-size.width / 2, -size.height / 2);

    // Atmospheric radial glow in map center
    if (enableGlow) {
      final centerGlow = Paint()
        ..shader =
            RadialGradient(
              colors: [
                FigmaColors.neonPurple.withValues(alpha: 0.16),
                FigmaColors.cyanAccent.withValues(alpha: 0.06),
                Colors.transparent,
              ],
            ).createShader(
              Rect.fromCircle(
                center: Offset(size.width * 0.5, size.height * 0.5),
                radius: size.width * 0.55,
              ),
            );
      canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), centerGlow);
    }

    // Subtle administrative boundary polygons
    final roadPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final roadPath = Path()
      ..moveTo(size.width * 0.12, size.height * 0.18)
      ..lineTo(size.width * 0.25, size.height * 0.52)
      ..lineTo(size.width * 0.72, size.height * 0.15)
      ..moveTo(size.width * 0.30, size.height * 0.90)
      ..lineTo(size.width * 0.55, size.height * 0.58)
      ..lineTo(size.width * 0.88, size.height * 0.78);
    canvas.drawPath(roadPath, roadPaint);

    // Sungai Musi stylized curve across lower map
    final riverGlow = Paint()
      ..color = FigmaColors.cyanAccent.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;

    final riverCore = Paint()
      ..color = FigmaColors.cyanAccent.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    final riverPath = Path()
      ..moveTo(-10, size.height * 0.62)
      ..quadraticBezierTo(
        size.width * 0.35,
        size.height * 0.68,
        size.width * 0.55,
        size.height * 0.60,
      )
      ..quadraticBezierTo(
        size.width * 0.78,
        size.height * 0.52,
        size.width + 10,
        size.height * 0.54,
      );

    canvas.drawPath(riverPath, riverGlow);
    canvas.drawPath(riverPath, riverCore);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _WilayahMapPainter oldDelegate) {
    return oldDelegate.zoomLevel != zoomLevel ||
        oldDelegate.enableGlow != enableGlow;
  }
}
