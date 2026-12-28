import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/home_shell.dart';
import 'services/sheets_service.dart';
import 'theme/aurora_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  final service = SheetsService();
  final initialDark = await service.getDarkMode();
  runApp(UlpPagadenApp(service: service, initialDark: initialDark));
}

class UlpPagadenApp extends StatefulWidget {
  final SheetsService service;
  final bool initialDark;

  const UlpPagadenApp({
    super.key,
    required this.service,
    required this.initialDark,
  });

  @override
  State<UlpPagadenApp> createState() => _UlpPagadenAppState();
}

class _UlpPagadenAppState extends State<UlpPagadenApp> {
  late bool _isDark;

  @override
  void initState() {
    super.initState();
    _isDark = widget.initialDark;
  }

  void _toggleTheme() {
    setState(() => _isDark = !_isDark);
    widget.service.setDarkMode(_isDark);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ULP Pagaden 2026',
      debugShowCheckedModeBanner: false,
      theme: AuroraTheme.light(),
      darkTheme: AuroraTheme.dark(),
      themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
      home: HomeShell(
        service: widget.service,
        isDark: _isDark,
        onToggleTheme: _toggleTheme,
      ),
    );
  }
}
