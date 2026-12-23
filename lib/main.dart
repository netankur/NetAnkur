import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models/tool_item.dart';
import 'screens/home_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/tools_screen.dart';
import 'screens/webview_screen.dart';
import 'theme/app_theme.dart';
import 'widgets/app_toast.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NetAnkurApp());
}

class NetAnkurApp extends StatefulWidget {
  const NetAnkurApp({super.key});

  @override
  State<NetAnkurApp> createState() => _NetAnkurAppState();
}

class _NetAnkurAppState extends State<NetAnkurApp> {
  ThemeMode _themeMode = ThemeMode.dark;
  bool _showSplash = true;
  List<ToolItem> _tools = allTools;

  @override
  void initState() {
    super.initState();
    _loadTheme();
    _loadTools();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final isDark = prefs.getBool('is_dark') ?? true;
    setState(() => _themeMode = isDark ? ThemeMode.dark : ThemeMode.light);
  }

  Future<void> _loadTools() async {
    final live = await fetchToolsFromJson();
    if (mounted) {
      setState(() => _tools = live);
    }
  }

  Future<void> _toggleTheme(BuildContext ctx) async {
    final isDark = _themeMode == ThemeMode.dark;
    final next = !isDark;
    setState(() => _themeMode = next ? ThemeMode.dark : ThemeMode.light);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_dark', next);
    if (ctx.mounted) {
      AppToast.show(
        ctx,
        next ? 'Dark mode enabled' : 'Light mode enabled',
        icon: next ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
        duration: const Duration(milliseconds: 1600),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NetAnkur',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        child: _showSplash
            ? SplashScreen(
                onFinished: () => setState(() => _showSplash = false),
              )
            : Builder(
                builder: (innerCtx) => MainShell(
                  isDark: _themeMode == ThemeMode.dark,
                  tools: _tools,
                  onRefreshTools: _loadTools,
                  onToggleTheme: () => _toggleTheme(innerCtx),
                ),
              ),
      ),
    );
  }
}

class MainShell extends StatefulWidget {
  final bool isDark;
  final List<ToolItem> tools;
  final Future<void> Function() onRefreshTools;
  final VoidCallback onToggleTheme;

  const MainShell({
    super.key,
    required this.isDark,
    required this.tools,
    required this.onRefreshTools,
    required this.onToggleTheme,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final pages = [
      HomeScreen(
        isDark: widget.isDark,
        tools: widget.tools,
        onToggleTheme: widget.onToggleTheme,
        onSeeAllTools: () => setState(() => _index = 1),
      ),
      ToolsScreen(
        tools: widget.tools,
        onRefresh: widget.onRefreshTools,
      ),
      const WebViewScreen(
        title: 'NetAnkur Web',
        url: 'https://netankur.github.io/home/index.html',
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border(top: BorderSide(color: colors.outline, width: 1)),
        ),
        child: SafeArea(
          child: SizedBox(
            height: 60,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavItem(
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home_rounded,
                  label: 'Home',
                  selected: _index == 0,
                  onTap: () => setState(() => _index = 0),
                ),
                _NavItem(
                  icon: Icons.grid_view_outlined,
                  activeIcon: Icons.grid_view_rounded,
                  label: 'Tools',
                  selected: _index == 1,
                  onTap: () => setState(() => _index = 1),
                ),
                _NavItem(
                  icon: Icons.public_outlined,
                  activeIcon: Icons.public_rounded,
                  label: 'Web',
                  selected: _index == 2,
                  onTap: () => setState(() => _index = 2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final fg =
        selected ? colors.onSurface : colors.onSurface.withOpacity(0.45);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 84,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? activeIcon : icon, size: 22, color: fg),
            const SizedBox(height: 3),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
