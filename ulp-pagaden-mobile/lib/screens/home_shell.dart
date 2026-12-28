import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/monitoring_models.dart';
import '../services/sheets_service.dart';
import '../services/whatsapp_formatter.dart';
import '../theme/aurora_theme.dart';
import 'kinerja_screen.dart';
import 'ringkasan_screen.dart';
import 'sync_screen.dart';

class HomeShell extends StatefulWidget {
  final SheetsService service;
  final bool isDark;
  final VoidCallback onToggleTheme;

  const HomeShell({
    super.key,
    required this.service,
    required this.isDark,
    required this.onToggleTheme,
  });

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;
  DashboardData? _data;
  Map<String, Map<String, KinerjaNote>> _notes = {'kwh': {}, 'va': {}, 'pelanggan': {}};
  int? _selectedMonthIdx;
  bool _isSyncing = false;
  int _refreshSeconds = 60;
  int _latencyMs = 0;
  String _endpoint = '';
  Timer? _autoTimer;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    _endpoint = await widget.service.getEndpoint();
    _refreshSeconds = await widget.service.getRefreshSeconds();
    _notes = await widget.service.loadNotes();
    await _syncData(silent: true);
    _restartAutoSync();
  }

  void _restartAutoSync() {
    _autoTimer?.cancel();
    if (_refreshSeconds > 0) {
      _autoTimer = Timer.periodic(Duration(seconds: _refreshSeconds), (_) {
        _syncData(silent: true);
      });
    }
  }

  Future<void> _syncData({bool silent = false}) async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);
    try {
      final result = await widget.service.fetchDashboard();
      if (!mounted) return;
      setState(() {
        _data = result.data;
        _latencyMs = result.latencyMs;
        if (result.remoteNotes != null) {
          _notes = result.remoteNotes!;
        }
        _selectedMonthIdx ??= result.data.latestActiveMonthIdx;
      });
      if (!silent) {
        _showSnack('Sinkronisasi selesai (${result.latencyMs} ms)');
      }
    } catch (e) {
      if (!silent && mounted) _showSnack('Gagal sinkronisasi: $e');
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  Future<void> _saveNote(String kinerja, String monthEn, String sup, String les, String str) async {
    final updated = await widget.service.saveNote(
      current: _notes,
      kinerja: kinerja,
      monthEn: monthEn,
      supportUp3: sup,
      lessonLearn: les,
      strategiTindakLanjut: str,
    );
    if (!mounted) return;
    setState(() => _notes = updated);
    _showSnack('Catatan evaluasi berhasil disimpan.');
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _openWhatsAppSheet() {
    final data = _data;
    if (data == null) return;
    final mIdx = _selectedMonthIdx ?? data.latestActiveMonthIdx;
    bool compact = false;
    bool includeNotes = true;
    final ctrl = TextEditingController(
      text: WhatsAppFormatter.buildOverview(
        data: data, monthIdx: mIdx, notes: _notes, compact: compact, includeNotes: includeNotes,
      ),
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          void rebuildText() {
            ctrl.text = WhatsAppFormatter.buildOverview(
              data: data, monthIdx: mIdx, notes: _notes, compact: compact, includeNotes: includeNotes,
            );
          }

          return DraggableScrollableSheet(
            initialChildSize: 0.84,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            builder: (_, scrollCtrl) => GlassCard(
              radius: 22,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Format Chat WhatsApp — Overview',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ChoiceChip(
                        label: const Text('Laporan Lengkap'),
                        selected: !compact,
                        onSelected: (_) => setSheetState(() {
                          compact = false;
                          rebuildText();
                        }),
                      ),
                      ChoiceChip(
                        label: const Text('Ringkas'),
                        selected: compact,
                        onSelected: (_) => setSheetState(() {
                          compact = true;
                          rebuildText();
                        }),
                      ),
                      FilterChip(
                        label: const Text('Sertakan Evaluasi'),
                        selected: includeNotes,
                        onSelected: (v) => setSheetState(() {
                          includeNotes = v;
                          rebuildText();
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: TextField(
                      controller: ctrl,
                      maxLines: null,
                      expands: true,
                      textAlignVertical: TextAlignVertical.top,
                      style: const TextStyle(fontSize: 13, height: 1.55),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.black.withValues(alpha: widget.isDark ? 0.35 : 0.05),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.copy, size: 18),
                          label: const Text('Salin Teks'),
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: ctrl.text));
                            if (ctx.mounted) {
                              Navigator.pop(ctx);
                              _showSnack('Format WhatsApp berhasil disalin!');
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: AuroraColors.whatsapp),
                          icon: const Icon(Icons.send, size: 18),
                          label: const Text('Kirim WhatsApp'),
                          onPressed: () async {
                            final uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(ctrl.text)}');
                            await launchUrl(uri, mode: LaunchMode.externalApplication);
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final activeIdx = data == null ? 0 : (_selectedMonthIdx ?? data.latestActiveMonthIdx);
    final isWide = MediaQuery.of(context).size.width >= 900;

    final destinations = const [
      (icon: Icons.dashboard_rounded, label: 'Ringkasan'),
      (icon: Icons.bolt_rounded, label: 'Total kWh'),
      (icon: Icons.trending_up_rounded, label: 'Total VA'),
      (icon: Icons.people_alt_rounded, label: 'Penambahan Pelanggan'),
      (icon: Icons.sync_rounded, label: 'Sync & Info'),
    ];

    Widget body;
    if (data == null) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      body = IndexedStack(
        index: _tabIndex,
        children: [
          RingkasanScreen(data: data, monthIdx: activeIdx, onCopyInsight: (txt) async {
            await Clipboard.setData(ClipboardData(text: txt));
            _showSnack('Insight AI Gemini disalin!');
          }),
          KinerjaScreen(
            kinerjaKey: 'kwh',
            title: 'Total kWh TR TM TT',
            sheet: data.kwh,
            monthIdx: activeIdx,
            accent: AuroraColors.cyan,
            note: _notes['kwh']?[data.kwh.months[activeIdx].monthEn] ?? const KinerjaNote(),
            onSaveNote: (s, l, st) => _saveNote('kwh', data.kwh.months[activeIdx].monthEn, s, l, st),
            onOpenWhatsApp: _openWhatsAppSheet,
          ),
          KinerjaScreen(
            kinerjaKey: 'va',
            title: 'Total VA TR TM TT',
            sheet: data.va,
            monthIdx: activeIdx,
            accent: AuroraColors.yellow,
            note: _notes['va']?[data.va.months[activeIdx].monthEn] ?? const KinerjaNote(),
            onSaveNote: (s, l, st) => _saveNote('va', data.va.months[activeIdx].monthEn, s, l, st),
            onOpenWhatsApp: _openWhatsAppSheet,
          ),
          KinerjaScreen(
            kinerjaKey: 'pelanggan',
            title: 'Penambahan Jumlah Pelanggan',
            sheet: data.pelanggan,
            monthIdx: activeIdx,
            accent: AuroraColors.emerald,
            note: _notes['pelanggan']?[data.pelanggan.months[activeIdx].monthEn] ?? const KinerjaNote(),
            onSaveNote: (s, l, st) => _saveNote('pelanggan', data.pelanggan.months[activeIdx].monthEn, s, l, st),
            onOpenWhatsApp: _openWhatsAppSheet,
          ),
          SyncScreen(
            endpoint: _endpoint,
            source: data.source,
            fetchedAt: data.fetchedAt,
            latencyMs: _latencyMs,
            refreshSeconds: _refreshSeconds,
            isDark: widget.isDark,
            onToggleTheme: widget.onToggleTheme,
            onSaveEndpoint: (url) async {
              await widget.service.setEndpoint(url);
              setState(() => _endpoint = url);
              await _syncData(silent: false);
            },
            onChangeRefresh: (sec) async {
              await widget.service.setRefreshSeconds(sec);
              setState(() => _refreshSeconds = sec);
              _restartAutoSync();
              _showSnack(sec > 0 ? 'Auto-sync setiap $sec detik' : 'Auto-sync mode Manual');
            },
          ),
        ],
      );
    }

    return AuroraBackground(
      isDark: widget.isDark,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(68),
          child: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: AppBar(
                backgroundColor: widget.isDark
                    ? const Color(0xFF0A1128).withValues(alpha: 0.65)
                    : Colors.white.withValues(alpha: 0.68),
                elevation: 0,
                titleSpacing: 12,
                title: Row(
                  children: [
                    const BrandLogosCapsule(height: 26),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Flexible(
                                child: Text(
                                  'ULP Pagaden 2026',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AuroraColors.amber.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: const Text(
                                  'READ-ONLY',
                                  style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: AuroraColors.amber),
                                ),
                              ),
                            ],
                          ),
                          if (data != null && data.kwh.months.isNotEmpty)
                            Text(
                              'Periode: ${data.kwh.months[activeIdx].monthId} 2026 • ${data.source == 'apps-script-live' ? 'LIVE' : 'SNAPSHOT'}',
                              style: TextStyle(
                                fontSize: 11,
                                color: widget.isDark ? const Color(0xFFA6BDD8) : const Color(0xFF475569),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                actions: [
                  if (data != null && data.kwh.months.isNotEmpty)
                    PopupMenuButton<int>(
                      tooltip: 'Pilih Periode Bulan',
                      icon: const Icon(Icons.calendar_month_rounded),
                      onSelected: (v) => setState(() => _selectedMonthIdx = v),
                      itemBuilder: (_) => data.kwh.months
                          .map((m) => PopupMenuItem<int>(
                                value: m.idx,
                                child: Text('${m.monthId} 2026${m.hasData ? '' : ' (Kosong)'}'),
                              ))
                          .toList(),
                    ),
                  IconButton(
                    tooltip: 'Format Chat WhatsApp',
                    icon: const Icon(Icons.chat_rounded, color: AuroraColors.emerald),
                    onPressed: _openWhatsAppSheet,
                  ),
                  IconButton(
                    tooltip: 'Sync Sekarang',
                    icon: _isSyncing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh_rounded),
                    onPressed: () => _syncData(silent: false),
                  ),
                  IconButton(
                    tooltip: 'Ganti Tema',
                    icon: Icon(widget.isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
                    onPressed: widget.onToggleTheme,
                  ),
                ],
              ),
            ),
          ),
        ),
        body: isWide
            ? Row(
                children: [
                  ClipRect(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                      child: NavigationRail(
                        backgroundColor: widget.isDark
                            ? const Color(0xFF0A1024).withValues(alpha: 0.45)
                            : Colors.white.withValues(alpha: 0.55),
                        extended: true,
                        selectedIndex: _tabIndex,
                        onDestinationSelected: (i) => setState(() => _tabIndex = i),
                        destinations: destinations
                            .map((d) => NavigationRailDestination(
                                  icon: Icon(d.icon),
                                  label: Text(d.label),
                                ))
                            .toList(),
                      ),
                    ),
                  ),
                  Expanded(child: RefreshIndicator(onRefresh: () => _syncData(), child: body)),
                ],
              )
            : RefreshIndicator(onRefresh: () => _syncData(), child: body),
        bottomNavigationBar: isWide
            ? null
            : ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                  child: NavigationBar(
                    height: 66,
                    backgroundColor: widget.isDark
                        ? const Color(0xFF0A1128).withValues(alpha: 0.72)
                        : Colors.white.withValues(alpha: 0.78),
                    selectedIndex: _tabIndex,
                    onDestinationSelected: (i) => setState(() => _tabIndex = i),
                    labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                    destinations: const [
                      NavigationDestination(icon: Icon(Icons.dashboard_rounded), label: 'Ringkasan'),
                      NavigationDestination(icon: Icon(Icons.bolt_rounded), label: 'kWh'),
                      NavigationDestination(icon: Icon(Icons.trending_up_rounded), label: 'Daya VA'),
                      NavigationDestination(icon: Icon(Icons.people_alt_rounded), label: 'Pelanggan'),
                      NavigationDestination(icon: Icon(Icons.sync_rounded), label: 'Sync'),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
