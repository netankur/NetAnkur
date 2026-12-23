import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

class ToolItem {
  final String id;
  final String title;
  final String subtitle;
  final String category;
  final String path;
  final IconData icon;
  final Color color;
  final bool featured;

  const ToolItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.path,
    required this.icon,
    required this.color,
    this.featured = false,
  });

  String get fullUrl => path.startsWith('http')
      ? path
      : 'https://netankur.github.io$path';

  factory ToolItem.fromJson(Map<String, dynamic> json) {
    final title = (json['title'] ?? '').toString().trim();
    final url = (json['url'] ?? '').toString().trim();
    final desc = (json['description'] ?? '').toString().trim();
    final lower = '$title $url'.toLowerCase();

    final category = _inferCategory(lower);
    final icon = _inferIcon(lower);
    final color = _inferColor(category);
    final featured = lower.contains('resume') ||
        lower.contains('pdf generator') ||
        lower.contains('image to pdf') ||
        lower.contains('qr code') ||
        lower.contains('qr scan') ||
        lower.contains('ai chat');

    return ToolItem(
      id: url.isNotEmpty ? url : title.toLowerCase().replaceAll(' ', '-'),
      title: title,
      subtitle: desc.isNotEmpty ? desc : category,
      category: category,
      path: url.startsWith('/') ? url : '/$url',
      icon: icon,
      color: color,
      featured: featured,
    );
  }

  static String _inferCategory(String s) {
    if (s.contains('pdf') || s.contains('resume') || s.contains('cv')) {
      return 'PDF & Docs';
    }
    if (s.contains('image') || s.contains('colour') || s.contains('color') || s.contains('wallpaper')) {
      return 'Image';
    }
    if (s.contains('ai') || s.contains('text') || s.contains('markdown') || s.contains('word') || s.contains('dictionary')) {
      return 'AI & Text';
    }
    if (s.contains('qr') || s.contains('html') || s.contains('css') || s.contains('gradient') || s.contains('minify') || s.contains('encrypt') || s.contains('password') || s.contains('url') || s.contains('code')) {
      return 'Dev & QR';
    }
    if (s.contains('game') || s.contains('maze') || s.contains('tic-tac') || s.contains('dice') || s.contains('memory')) {
      return 'Games & Fun';
    }
    return 'Productivity';
  }

  static IconData _inferIcon(String s) {
    if (s.contains('ai')) return Icons.auto_awesome_rounded;
    if (s.contains('resume') || s.contains('cv')) return Icons.description_rounded;
    if (s.contains('pdf')) return Icons.picture_as_pdf_rounded;
    if (s.contains('qr-scan') || s.contains('qr scan')) return Icons.qr_code_scanner_rounded;
    if (s.contains('qr')) return Icons.qr_code_2_rounded;
    if (s.contains('image') || s.contains('wallpaper')) return Icons.image_rounded;
    if (s.contains('colour') || s.contains('color') || s.contains('palette')) return Icons.palette_rounded;
    if (s.contains('gradient')) return Icons.gradient_rounded;
    if (s.contains('password') || s.contains('encrypt')) return Icons.lock_rounded;
    if (s.contains('html') || s.contains('minify')) return Icons.code_rounded;
    if (s.contains('markdown') || s.contains('text')) return Icons.article_rounded;
    if (s.contains('emi') || s.contains('calc')) return Icons.calculate_rounded;
    if (s.contains('unit')) return Icons.swap_horiz_rounded;
    if (s.contains('pomodoro') || s.contains('timer')) return Icons.timer_rounded;
    if (s.contains('to-do') || s.contains('todo')) return Icons.check_circle_rounded;
    if (s.contains('weather')) return Icons.cloud_rounded;
    if (s.contains('whiteboard') || s.contains('draw')) return Icons.draw_rounded;
    if (s.contains('speech')) return Icons.record_voice_over_rounded;
    if (s.contains('music')) return Icons.music_note_rounded;
    if (s.contains('game') || s.contains('maze') || s.contains('tic') || s.contains('dice') || s.contains('memory')) {
      return Icons.sports_esports_rounded;
    }
    return Icons.widgets_rounded;
  }

  static Color _inferColor(String category) {
    switch (category) {
      case 'PDF & Docs':
        return const Color(0xFFEF4444);
      case 'Image':
        return const Color(0xFFF59E0B);
      case 'AI & Text':
        return const Color(0xFF8B5CF6);
      case 'Dev & QR':
        return const Color(0xFF06B6D4);
      case 'Games & Fun':
        return const Color(0xFFEC4899);
      default:
        return const Color(0xFF3B82F6);
    }
  }
}

const String toolsJsonUrl = 'https://netankur.github.io/home/json/tools.json';

Future<List<ToolItem>> fetchToolsFromJson() async {
  try {
    final dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: const {'Cache-Control': 'no-cache', 'Pragma': 'no-cache'},
    ));
    final ts = DateTime.now().millisecondsSinceEpoch;
    final res = await dio.get<dynamic>('$toolsJsonUrl?t=$ts');
    final raw = res.data is String ? jsonDecode(res.data as String) : res.data;
    if (raw is List) {
      final list = raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .where((e) => (e['status'] ?? 'live').toString().toLowerCase() == 'live')
          .map(ToolItem.fromJson)
          .where((t) => t.title.isNotEmpty)
          .toList();
      if (list.isNotEmpty) return list;
    }
  } catch (_) {}
  return allTools;
}

const List<String> toolCategories = [
  'All',
  'PDF & Docs',
  'Image',
  'AI & Text',
  'Dev & QR',
  'Productivity',
  'Games & Fun',
];

const List<ToolItem> allTools = [
  ToolItem(
    id: 'ai-chat',
    title: 'AI Chat',
    subtitle: 'Interactive AI Assistant',
    category: 'AI & Text',
    path: '/tool/ai-chat.html',
    icon: Icons.auto_awesome_rounded,
    color: Color(0xFF8B5CF6),
    featured: true,
  ),
  ToolItem(
    id: 'resume',
    title: 'Resume Builder',
    subtitle: 'Craft professional resumes',
    category: 'PDF & Docs',
    path: '/tool/resume.html',
    icon: Icons.description_rounded,
    color: Color(0xFF6366F1),
    featured: true,
  ),
  ToolItem(
    id: 'pdf',
    title: 'PDF Generator',
    subtitle: 'Create custom PDF documents',
    category: 'PDF & Docs',
    path: '/tool/pdf.html',
    icon: Icons.picture_as_pdf_rounded,
    color: Color(0xFFEF4444),
    featured: true,
  ),
  ToolItem(
    id: 'qr-code',
    title: 'QR Generator',
    subtitle: 'Custom QR codes instantly',
    category: 'Dev & QR',
    path: '/tool/qr-code.html',
    icon: Icons.qr_code_2_rounded,
    color: Color(0xFF06B6D4),
    featured: true,
  ),
  ToolItem(
    id: 'qr-scan',
    title: 'QR Scanner',
    subtitle: 'Scan QR codes with camera',
    category: 'Dev & QR',
    path: '/tool/qr-scan.html',
    icon: Icons.qr_code_scanner_rounded,
    color: Color(0xFF14B8A6),
    featured: true,
  ),
  ToolItem(
    id: 'image-optimizer',
    title: 'Image Optimizer',
    subtitle: 'Compress images cleanly',
    category: 'Image',
    path: '/tool/image-optimizer.html',
    icon: Icons.photo_size_select_large_rounded,
    color: Color(0xFFF59E0B),
    featured: true,
  ),
];
