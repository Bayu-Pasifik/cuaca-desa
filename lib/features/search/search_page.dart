import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../data/model/region.dart';
import '../../data/repo/region_repository.dart';
import 'favorites_controller.dart';
import 'location_service.dart';

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key, this.firstRun = false});

  /// Layar pertama kali: tanpa tombol kembali.
  final bool firstRun;

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final _controller = TextEditingController();
  Timer? _debounce;
  String _query = '';
  List<Region> _suggestions = const [];
  bool _gpsBusy = false;
  String? _gpsError;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) {
        setState(() {
          _query = value;
          _suggestions = const [];
          _gpsError = null;
        });
      }
    });
  }

  Future<void> _choose(Region region) async {
    final result = await ref.read(favoritesProvider.notifier).add(region);
    if (!mounted) return;
    switch (result) {
      case AddResult.full:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Maksimal $maxFavorites lokasi. Hapus salah satu dulu.'),
          ),
        );
        return;
      case AddResult.alreadyExists:
        await ref.read(favoritesProvider.notifier).setPrimary(region);
      case AddResult.added:
        break;
    }
    unawaited(HapticFeedback.selectionClick());
    if (!widget.firstRun && mounted) Navigator.of(context).pop();
  }

  Future<void> _useGps(RegionIndex index) async {
    setState(() {
      _gpsBusy = true;
      _gpsError = null;
      _suggestions = const [];
    });
    try {
      final region = await LocationService().findNearest(index);
      if (!mounted) return;
      await _choose(region);
    } on GpsException catch (e) {
      if (!mounted) return;
      setState(() {
        _gpsError = e.message;
        _suggestions = e.candidates;
      });
    } finally {
      if (mounted) setState(() => _gpsBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final indexAsync = ref.watch(regionIndexProvider);
    final fav = ref.watch(favoritesProvider);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.firstRun,
        title: Text(widget.firstRun ? 'Pilih lokasi' : 'Tambah lokasi'),
      ),
      body: indexAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Gagal memuat data wilayah: $e')),
        data: (index) {
          final results =
              _suggestions.isNotEmpty ? _suggestions : index.search(_query);
          return Column(
            children: [
              if (widget.firstRun)
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Text(
                    'Cari desa atau kelurahan untuk melihat prakiraan cuaca BMKG.',
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _controller,
                  autofocus: false,
                  textInputAction: TextInputAction.search,
                  onChanged: _onChanged,
                  decoration: InputDecoration(
                    hintText: 'Nama desa, kelurahan, atau kecamatan',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: _gpsBusy ? null : () => _useGps(index),
                    icon: _gpsBusy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location),
                    label: const Text('Gunakan lokasi saya'),
                  ),
                ),
              ),
              if (_gpsError != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Text(
                    _gpsError!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              const SizedBox(height: 8),
              Expanded(
                child: results.isEmpty
                    ? Center(
                        child: Text(
                          _query.trim().length < 2
                              ? 'Ketik minimal 2 huruf.'
                              : 'Tidak ada hasil untuk "$_query".',
                        ),
                      )
                    : ListView.builder(
                        itemCount: results.length,
                        itemBuilder: (context, i) {
                          final r = results[i];
                          final saved = fav.favorites.contains(r);
                          return ListTile(
                            title: Text(r.name),
                            subtitle: Text('${r.subtitle}, ${r.provinsi}'),
                            trailing:
                                saved ? const Icon(Icons.check_circle) : null,
                            onTap: () => _choose(r),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
