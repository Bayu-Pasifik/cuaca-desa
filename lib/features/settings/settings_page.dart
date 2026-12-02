import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/settings.dart';

final _versionProvider = FutureProvider<String>((ref) async {
  final info = await PackageInfo.fromPlatform();
  return '${info.version} (${info.buildNumber})';
});

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final ctrl = ref.read(settingsProvider.notifier);
    final version = ref.watch(_versionProvider).value ?? '';
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        children: [
          const _Header('Tampilan'),
          ListTile(
            title: const Text('Satuan suhu'),
            subtitle: const Text('Data BMKG dalam °C; °F dihitung di aplikasi.'),
            trailing: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('°C')),
                ButtonSegment(value: true, label: Text('°F')),
              ],
              selected: {s.fahrenheit},
              onSelectionChanged: (v) => ctrl.setFahrenheit(v.first),
              showSelectedIcon: false,
            ),
          ),
          SwitchListTile(
            title: const Text('Hemat daya'),
            subtitle: const Text(
              'Latar menjadi gradien statis tanpa animasi hujan, awan, dan '
              'lainnya. Hemat baterai di HP lama.',
            ),
            value: s.powerSave,
            onChanged: ctrl.setPowerSave,
          ),
          const Divider(),
          const _Header('Tentang'),
          const ListTile(
            leading: Icon(Icons.cloud_outlined),
            title: Text('Sumber data cuaca'),
            subtitle: Text(
              'Badan Meteorologi, Klimatologi, dan Geofisika (BMKG). '
              'Prakiraan per desa/kelurahan.',
            ),
          ),
          const ListTile(
            leading: Icon(Icons.map_outlined),
            title: Text('Data wilayah'),
            subtitle: Text(
              'Kode dan nama wilayah sesuai Kepmendagri No 300.2.2-2138 '
              'Tahun 2025, dari proyek cahyadsn/wilayah (lisensi MIT).',
            ),
          ),
          const ListTile(
            leading: Icon(Icons.lock_outline),
            title: Text('Privasi'),
            subtitle: Text(
              'Lokasi hanya diproses di perangkat saat Anda menekan '
              '"Gunakan lokasi saya". Tidak ada akun dan tidak ada pelacak.',
            ),
          ),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: const Text('Lisensi sumber terbuka'),
            onTap: () => showLicensePage(
              context: context,
              applicationName: 'Cuaca Desa',
              applicationVersion: version,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Text(
                'Cuaca Desa $version',
                style: text.bodySmall,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }
}
