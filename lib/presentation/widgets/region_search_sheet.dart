import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/weather_codes.dart';
import '../../domain/entities/location_and_settings.dart';
import '../providers/app_providers.dart';
import 'app_chrome_widgets.dart';

/// Modal bottom sheet pencarian wilayah Kemendagri (`adm4`) dari `wilayah.sqlite`
/// dengan debounce agar pengetikan tetap responsif.
class RegionSearchSheet extends ConsumerStatefulWidget {
  final String title;
  final String? subtitle;
  final Set<String> excludedAdm4;
  final FutureOr<void> Function(RegionLocation selected) onSelected;

  const RegionSearchSheet({
    super.key,
    required this.title,
    this.subtitle,
    this.excludedAdm4 = const {},
    required this.onSelected,
  });

  @override
  ConsumerState<RegionSearchSheet> createState() => _RegionSearchSheetState();
}

class _RegionSearchSheetState extends ConsumerState<RegionSearchSheet> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  List<RegionLocation> _results = const [];
  bool _isLoading = true;
  int _searchSeq = 0;

  @override
  void initState() {
    super.initState();
    _runSearch('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(AppConstants.searchDebounce, () {
      _runSearch(value);
    });
  }

  void _clearQuery() {
    _controller.clear();
    _debounce?.cancel();
    setState(() {});
    _runSearch('');
  }

  Future<void> _runSearch(String query) async {
    final seq = ++_searchSeq;
    if (mounted) {
      setState(() => _isLoading = true);
    }

    final rows = await ref
        .read(locationServiceProvider)
        .searchRegionsAsync(query: query);

    if (!mounted || seq != _searchSeq) return;

    final filtered = widget.excludedAdm4.isEmpty
        ? rows
        : rows.where((r) => !widget.excludedAdm4.contains(r.adm4)).toList();

    setState(() {
      _results = filtered;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: FigmaColors.textMut(context).withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          SizedBox(height: 14),
          Text(
            widget.title,
            style: TextStyle(
              color: FigmaColors.textPrim(context),
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (widget.subtitle != null) ...[
            SizedBox(height: 4),
            Text(
              widget.subtitle!,
              style: TextStyle(
                color: FigmaColors.textSec(context),
                fontSize: 12,
              ),
            ),
          ],
          SizedBox(height: 12),
          TextField(
            controller: _controller,
            autofocus: true,
            onChanged: _onQueryChanged,
            style: TextStyle(color: FigmaColors.textPrim(context)),
            decoration: InputDecoration(
              hintText: 'Ketik kelurahan, kecamatan, kota, atau kode ADM4...',
              hintStyle: TextStyle(
                color: FigmaColors.textSec(context),
                fontSize: 13,
              ),
              prefixIcon: Icon(
                Icons.search_rounded,
                color: FigmaColors.cyanAccent,
              ),
              suffixIcon: _isLoading
                  ? Padding(
                      padding: EdgeInsets.all(13),
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: FigmaColors.cyanAccent,
                        ),
                      ),
                    )
                  : (_controller.text.isNotEmpty
                        ? IconButton(
                            onPressed: _clearQuery,
                            icon: Icon(
                              Icons.close_rounded,
                              color: FigmaColors.textSec(context),
                              size: 18,
                            ),
                          )
                        : null),
              filled: true,
              fillColor: FigmaColors.bg(context).withValues(alpha: 0.6),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(22),
                borderSide: BorderSide(color: FigmaColors.border(context)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(22),
                borderSide: BorderSide(color: FigmaColors.border(context)),
              ),
            ),
          ),
          SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 300),
            child: _results.isEmpty && !_isLoading
                ? Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text(
                        'Wilayah tidak ditemukan.',
                        style: TextStyle(color: FigmaColors.textSec(context)),
                      ),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: _results.length,
                    separatorBuilder: (_, _) => SizedBox(height: 8),
                    itemBuilder: (_, idx) {
                      final item = _results[idx];
                      return ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                          side: BorderSide(
                            color: FigmaColors.border(context),
                          ),
                        ),
                        tileColor: FigmaColors.bg(context).withValues(alpha: 0.4),
                        leading: Icon(
                          Icons.location_on_outlined,
                          color: FigmaColors.neonPink,
                        ),
                        title: Text(
                          'Kel. ${item.village}',
                          style: TextStyle(
                            color: FigmaColors.textPrim(context),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '${item.district}, ${item.city} • ${item.adm4}',
                          style: TextStyle(
                            color: FigmaColors.textSec(context),
                            fontSize: 11.5,
                          ),
                        ),
                        onTap: () => widget.onSelected(item),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
