import 'package:flutter/material.dart';
import '../theme/aurora_theme.dart';

class SyncScreen extends StatefulWidget {
  final String endpoint;
  final String source;
  final String fetchedAt;
  final int latencyMs;
  final int refreshSeconds;
  final bool isDark;
  final VoidCallback onToggleTheme;
  final Future<void> Function(String url) onSaveEndpoint;
  final Future<void> Function(int seconds) onChangeRefresh;

  const SyncScreen({
    super.key,
    required this.endpoint,
    required this.source,
    required this.fetchedAt,
    required this.latencyMs,
    required this.refreshSeconds,
    required this.isDark,
    required this.onToggleTheme,
    required this.onSaveEndpoint,
    required this.onChangeRefresh,
  });

  @override
  State<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends State<SyncScreen> {
  late TextEditingController _urlCtrl;

  @override
  void initState() {
    super.initState();
    _urlCtrl = TextEditingController(text: widget.endpoint);
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        GlassCard(
          topAccent: AuroraColors.cyan,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Status Sinkronisasi Realtime', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              _kv('Unit', 'PLN III 09 ULP Pagaden 2026'),
              _kv('Sumber Data', widget.source.toUpperCase()),
              _kv('Latensi', '${widget.latencyMs} ms'),
              _kv('Kebijakan Akses', 'Data Numerik Read-Only • Catatan Editable'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GlassCard(
          topAccent: AuroraColors.violet,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Endpoint Realtime (Apps Script / Server Lokal)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              const Text(
                'Masukkan Web App URL dari Google Apps Script (Code.gs) agar aplikasi Android & iPhone mengambil data langsung dari Google Sheets secara realtime di mana saja.',
                style: TextStyle(fontSize: 12.5, color: Colors.grey, height: 1.5),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _urlCtrl,
                decoration: InputDecoration(
                  hintText: 'https://script.google.com/macros/s/.../exec',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(11)),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      icon: const Icon(Icons.check_circle_outline, size: 18),
                      label: const Text('Simpan & Sync'),
                      onPressed: () => widget.onSaveEndpoint(_urlCtrl.text),
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton(
                    onPressed: () {
                      _urlCtrl.clear();
                      widget.onSaveEndpoint('');
                    },
                    child: const Text('Reset Snapshot'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Preferensi Aplikasi', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Mode Gelap (Dark Glassmorphism Aurora)'),
                value: widget.isDark,
                onChanged: (_) => widget.onToggleTheme(),
              ),
              const Divider(),
              const Text('Interval Auto-Sync', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final sec in const [30, 60, 300, 0])
                    ChoiceChip(
                      label: Text(sec == 0 ? 'Manual' : (sec < 60 ? '${sec}s' : '${sec ~/ 60} mnt')),
                      selected: widget.refreshSeconds == sec,
                      onSelected: (_) => widget.onChangeRefresh(sec),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _kv(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: const TextStyle(fontSize: 12.5, color: Colors.grey)),
          Flexible(child: Text(v, textAlign: TextAlign.right, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }
}
