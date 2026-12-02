import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../search/favorites_controller.dart';
import '../search/search_page.dart';
import '../../ui/app_route.dart';
import '../settings/settings_page.dart';
import 'forecast_view.dart';
import 'location_sheet.dart';

/// Layar utama: geser horizontal untuk berpindah antar lokasi tersimpan.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  late final PageController _pages;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    final fav = ref.read(favoritesProvider);
    final start = fav.favorites.indexOf(fav.primary!);
    _index = start < 0 ? 0 : start;
    _pages = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _openSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => LocationSheet(
        onAdd: () {
          Navigator.of(context).pop();
          Navigator.of(context).push(
            AppPageRoute<void>(builder: (_) => const SearchPage()),
          );
        },
        onSelect: (i) {
          Navigator.of(context).pop();
          _pages.animateToPage(
            i,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final favorites = ref.watch(favoritesProvider).favorites;
    ref.listen(favoritesProvider, (prev, next) {
      final before = prev?.favorites.length ?? 0;
      if (next.favorites.length > before && _pages.hasClients) {
        // Lokasi baru ditambah: langsung tampilkan.
        _pages.animateToPage(
          next.favorites.length - 1,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        );
      }
    });

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFF0B1D3A),
      body: Stack(
        children: [
          PageView.builder(
            controller: _pages,
            itemCount: favorites.length,
            onPageChanged: (i) {
              setState(() => _index = i);
              HapticFeedback.selectionClick();
            },
            itemBuilder: (context, i) => ForecastView(
              key: ValueKey(favorites[i].adm4),
              region: favorites[i],
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: SizedBox(
                height: 48,
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Pengaturan',
                      color: Colors.white,
                      icon: const Icon(Icons.settings_outlined),
                      onPressed: () => Navigator.of(context).push(
                        AppPageRoute<void>(
                          builder: (_) => const SettingsPage(),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < favorites.length; i++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: i == _index ? 18 : 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: i == _index
                                    ? Colors.white
                                    : const Color(0x80FFFFFF),
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Ganti lokasi',
                      color: Colors.white,
                      icon: const Icon(Icons.place_outlined),
                      onPressed: _openSheet,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
