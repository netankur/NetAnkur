import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/app_toast.dart';
import 'offline_screen.dart';

class WebViewScreen extends StatefulWidget {
  final String title;
  final String url;

  const WebViewScreen({
    super.key,
    required this.title,
    required this.url,
  });

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  InAppWebViewController? _controller;
  PullToRefreshController? _pullToRefreshController;
  double _progress = 0;
  bool _hasError = false;
  late String _currentUrl;

  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}(\.[a-z0-9]+)?$',
    caseSensitive: false,
  );

  @override
  void initState() {
    super.initState();
    _currentUrl = widget.url;
    _pullToRefreshController = PullToRefreshController(
      settings: PullToRefreshSettings(color: const Color(0xFF4F46E5)),
      onRefresh: () async {
        await _controller?.reload();
      },
    );
  }

  Future<Directory> _resolveDownloadDir() async {
    if (Platform.isAndroid) {
      final publicDownloads = Directory('/storage/emulated/0/Download');
      try {
        if (!await publicDownloads.exists()) {
          await publicDownloads.create(recursive: true);
        }
        final testFile = File('${publicDownloads.path}/.netankur_probe');
        await testFile.writeAsString('');
        await testFile.delete();
        return publicDownloads;
      } catch (_) {
        await Permission.storage.request();
        if (await publicDownloads.exists()) return publicDownloads;
      }
      final ext = await getExternalStorageDirectory();
      if (ext != null) return ext;
    }
    return getApplicationDocumentsDirectory();
  }

  String _extensionFromMime(String? mime) {
    if (mime == null || mime.isEmpty) return '';
    final m = mime.toLowerCase().split(';').first.trim();
    const map = {
      'application/pdf': '.pdf',
      'image/png': '.png',
      'image/jpeg': '.jpg',
      'image/jpg': '.jpg',
      'image/webp': '.webp',
      'image/svg+xml': '.svg',
      'text/plain': '.txt',
      'text/html': '.html',
      'text/csv': '.csv',
      'application/json': '.json',
      'application/zip': '.zip',
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet':
          '.xlsx',
      'application/vnd.ms-excel': '.xls',
    };
    return map[m] ?? '';
  }

  String _cleanToolPrefix() {
    final cleaned = widget.title
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return cleaned.isEmpty ? 'NetAnkur' : cleaned;
  }

  String _sanitizeFilename(String? suggested, String url, {String? mimeType}) {
    var name = (suggested ?? '').trim();

    // Detect UUID names leaked from blob: URLs (e.g. dd3565d3-e6bf-4be1-884c-5d93e6849bd.pdf)
    final isUuid = name.isNotEmpty && _uuidPattern.hasMatch(name);
    if (isUuid) {
      final dot = name.lastIndexOf('.');
      final ext = dot > 0 ? name.substring(dot) : _extensionFromMime(mimeType);
      name = '${_cleanToolPrefix()}_${DateTime.now().millisecondsSinceEpoch}$ext';
    }

    if (name.isEmpty && !url.startsWith('data:') && !url.startsWith('blob:')) {
      final uri = Uri.tryParse(url);
      if (uri != null && uri.pathSegments.isNotEmpty) {
        final seg = uri.pathSegments.last;
        if (!_uuidPattern.hasMatch(seg)) {
          name = seg;
        }
      }
    }

    if (name.isEmpty) {
      final ext = _extensionFromMime(mimeType);
      name = '${_cleanToolPrefix()}_${DateTime.now().millisecondsSinceEpoch}$ext';
    } else if (!name.contains('.')) {
      final ext = _extensionFromMime(mimeType);
      if (ext.isNotEmpty) name = '$name$ext';
    }

    return name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
  }

  Future<String> _uniquePath(Directory dir, String filename) async {
    var savePath = '${dir.path}/$filename';
    if (await File(savePath).exists()) {
      final dot = filename.lastIndexOf('.');
      final base = dot > 0 ? filename.substring(0, dot) : filename;
      final ext = dot > 0 ? filename.substring(dot) : '';
      savePath =
          '${dir.path}/${base}_${DateTime.now().millisecondsSinceEpoch}$ext';
    }
    return savePath;
  }

  Future<void> _saveBytes(Uint8List bytes, String filename) async {
    try {
      final saveDir = await _resolveDownloadDir();
      final savePath = await _uniquePath(saveDir, filename);
      await File(savePath).writeAsBytes(bytes, flush: true);
      final savedName = savePath.split('/').last;
      if (mounted) {
        AppToast.show(
          context,
          'Saved to Download/$savedName',
          icon: Icons.download_done_rounded,
          duration: const Duration(seconds: 4),
        );
      }
    } catch (_) {
      if (mounted) {
        AppToast.show(
          context,
          'Could not save $filename',
          icon: Icons.error_outline_rounded,
          isError: true,
        );
      }
    }
  }

  Future<void> _saveDataUrl(
    String dataUrl,
    String? suggestedFilename,
    String? mimeType,
  ) async {
    try {
      final commaIndex = dataUrl.indexOf(',');
      if (commaIndex == -1) throw const FormatException('Invalid data URL');
      final header = dataUrl.substring(5, commaIndex);
      final payload = dataUrl.substring(commaIndex + 1);
      final detectedMime = header.split(';').first;
      final isBase64 = header.contains(';base64');

      final bytes = isBase64
          ? base64Decode(payload)
          : Uint8List.fromList(utf8.encode(Uri.decodeComponent(payload)));
      final filename = _sanitizeFilename(
        suggestedFilename,
        dataUrl,
        mimeType: mimeType ?? detectedMime,
      );
      await _saveBytes(bytes, filename);
    } catch (_) {
      if (mounted) {
        AppToast.show(
          context,
          'Download failed',
          icon: Icons.error_outline_rounded,
          isError: true,
        );
      }
    }
  }

  Future<void> _fetchBlobViaJs(
    String blobUrl,
    String filename,
    String? mimeType,
  ) async {
    if (_controller == null) return;
    final safeUrl = jsonEncode(blobUrl);
    final safeName = jsonEncode(filename);
    final safeMime = jsonEncode(mimeType ?? '');
    await _controller!.evaluateJavascript(source: '''
      (async () => {
        try {
          const res = await fetch($safeUrl);
          const blob = await res.blob();
          const reader = new FileReader();
          reader.onloadend = () => {
            window.flutter_inappwebview.callHandler('saveFile', {
              dataUrl: reader.result,
              filename: $safeName,
              mimeType: blob.type || $safeMime
            });
          };
          reader.readAsDataURL(blob);
        } catch (e) {
          window.flutter_inappwebview.callHandler('saveFileError', String(e));
        }
      })();
    ''');
  }

  Future<void> _downloadFile(
    String url,
    String? suggestedFilename, {
    String? mimeType,
  }) async {
    final filename = _sanitizeFilename(
      suggestedFilename,
      url,
      mimeType: mimeType,
    );

    if (mounted) {
      AppToast.show(
        context,
        'Downloading $filename...',
        icon: Icons.downloading_rounded,
      );
    }

    if (url.startsWith('data:')) {
      await _saveDataUrl(url, filename, mimeType);
      return;
    }

    if (url.startsWith('blob:')) {
      await _fetchBlobViaJs(url, filename, mimeType);
      return;
    }

    try {
      final saveDir = await _resolveDownloadDir();
      final savePath = await _uniquePath(saveDir, filename);
      await Dio().download(url, savePath);
      final savedName = savePath.split('/').last;

      if (mounted) {
        AppToast.show(
          context,
          'Saved to Download/$savedName',
          icon: Icons.download_done_rounded,
          duration: const Duration(seconds: 4),
        );
      }
    } catch (_) {
      final uri = Uri.tryParse(url);
      if (uri != null && await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else if (mounted) {
        AppToast.show(
          context,
          'Download failed',
          icon: Icons.error_outline_rounded,
          isError: true,
        );
      }
    }
  }

  Future<void> _injectBlobDownloadInterceptor() async {
    await _controller?.evaluateJavascript(source: '''
      (() => {
        if (window.__netankurDownloadHooked) return;
        window.__netankurDownloadHooked = true;

        function handleAnchorDownload(href, filename) {
          if (!href) return false;
          if (href.startsWith('data:')) {
            window.flutter_inappwebview.callHandler('saveFile', {
              dataUrl: href,
              filename: filename || '',
              mimeType: ''
            });
            return true;
          }
          if (href.startsWith('blob:')) {
            fetch(href).then(r => r.blob()).then(blob => {
              const reader = new FileReader();
              reader.onloadend = () => {
                window.flutter_inappwebview.callHandler('saveFile', {
                  dataUrl: reader.result,
                  filename: filename || '',
                  mimeType: blob.type || ''
                });
              };
              reader.readAsDataURL(blob);
            }).catch(err => {
              window.flutter_inappwebview.callHandler('saveFileError', String(err));
            });
            return true;
          }
          return false;
        }

        const origClick = HTMLAnchorElement.prototype.click;
        HTMLAnchorElement.prototype.click = function() {
          const href = this.getAttribute('href') || this.href || '';
          const dl = this.getAttribute('download') || this.download || '';
          if ((href.startsWith('blob:') || href.startsWith('data:')) && (this.hasAttribute('download') || dl)) {
            handleAnchorDownload(href, dl);
            return;
          }
          return origClick.apply(this, arguments);
        };

        document.addEventListener('click', (e) => {
          const a = e.target && e.target.closest ? e.target.closest('a') : null;
          if (!a) return;
          const href = a.getAttribute('href') || a.href || '';
          const dl = a.getAttribute('download') || a.download || '';
          if ((href.startsWith('blob:') || href.startsWith('data:')) && (a.hasAttribute('download') || dl)) {
            e.preventDefault();
            e.stopPropagation();
            handleAnchorDownload(href, dl);
          }
        }, true);
      })();
    ''');
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (_controller != null && await _controller!.canGoBack()) {
          await _controller!.goBack();
        } else if (mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.title, overflow: TextOverflow.ellipsis),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded, size: 21),
              onPressed: () {
                setState(() => _hasError = false);
                _controller?.reload();
              },
            ),
            IconButton(
              icon: const Icon(Icons.ios_share_rounded, size: 20),
              onPressed: () {
                Share.share(_currentUrl);
                AppToast.show(
                  context,
                  'Ready to share link',
                  icon: Icons.share_rounded,
                );
              },
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(2),
            child: _progress < 1.0 && !_hasError
                ? LinearProgressIndicator(
                    value: _progress,
                    minHeight: 2,
                    backgroundColor: Colors.transparent,
                    valueColor: AlwaysStoppedAnimation(colors.primary),
                  )
                : const Divider(height: 1),
          ),
        ),
        body: _hasError
            ? OfflineScreen(
                onRetry: () {
                  setState(() => _hasError = false);
                  _controller?.loadUrl(
                    urlRequest: URLRequest(url: WebUri(_currentUrl)),
                  );
                },
              )
            : InAppWebView(
                initialUrlRequest: URLRequest(url: WebUri(widget.url)),
                pullToRefreshController: _pullToRefreshController,
                initialSettings: InAppWebViewSettings(
                  javaScriptEnabled: true,
                  domStorageEnabled: true,
                  databaseEnabled: true,
                  allowFileAccess: true,
                  allowContentAccess: true,
                  mediaPlaybackRequiresUserGesture: false,
                  useOnDownloadStart: true,
                  supportZoom: false,
                  cacheEnabled: false,
                  cacheMode: CacheMode.LOAD_NO_CACHE,
                  transparentBackground: false,
                ),
                onWebViewCreated: (controller) {
                  _controller = controller;
                  InAppWebViewController.clearAllCache();
                  controller.addJavaScriptHandler(
                    handlerName: 'saveFile',
                    callback: (args) async {
                      if (args.isEmpty || args.first is! Map) return;
                      final map = Map<String, dynamic>.from(args.first as Map);
                      final dataUrl = map['dataUrl']?.toString() ?? '';
                      final filename = map['filename']?.toString();
                      final mimeType = map['mimeType']?.toString();
                      if (dataUrl.isNotEmpty) {
                        await _saveDataUrl(dataUrl, filename, mimeType);
                      }
                    },
                  );
                  controller.addJavaScriptHandler(
                    handlerName: 'saveFileError',
                    callback: (args) {
                      if (mounted) {
                        AppToast.show(
                          context,
                          'Download failed',
                          icon: Icons.error_outline_rounded,
                          isError: true,
                        );
                      }
                    },
                  );
                },
                onLoadStart: (controller, url) {
                  if (url != null) {
                    setState(() {
                      _currentUrl = url.toString();
                      _hasError = false;
                    });
                  }
                },
                onLoadStop: (controller, url) async {
                  await _injectBlobDownloadInterceptor();
                },
                onProgressChanged: (controller, progress) {
                  if (progress == 100) {
                    _pullToRefreshController?.endRefreshing();
                  }
                  setState(() => _progress = progress / 100);
                },
                onReceivedError: (controller, request, error) {
                  if (request.isForMainFrame == true) {
                    _pullToRefreshController?.endRefreshing();
                    setState(() => _hasError = true);
                  }
                },
                onPermissionRequest: (controller, request) async {
                  await [
                    Permission.camera,
                    Permission.microphone,
                  ].request();
                  return PermissionResponse(
                    resources: request.resources,
                    action: PermissionResponseAction.GRANT,
                  );
                },
                onGeolocationPermissionsShowPrompt: (controller, origin) async {
                  final status = await Permission.locationWhenInUse.request();
                  return GeolocationPermissionShowPromptResponse(
                    origin: origin,
                    allow: status.isGranted,
                    retain: true,
                  );
                },
                onDownloadStartRequest: (controller, request) async {
                  await _downloadFile(
                    request.url.toString(),
                    request.suggestedFilename,
                    mimeType: request.mimeType,
                  );
                },
                shouldOverrideUrlLoading: (controller, action) async {
                  final uri = action.request.url;
                  if (uri == null) return NavigationActionPolicy.ALLOW;
                  final scheme = uri.scheme;
                  if (scheme != 'http' &&
                      scheme != 'https' &&
                      scheme != 'blob' &&
                      scheme != 'data') {
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(uri,
                          mode: LaunchMode.externalApplication);
                    }
                    return NavigationActionPolicy.CANCEL;
                  }
                  return NavigationActionPolicy.ALLOW;
                },
              ),
      ),
    );
  }
}
