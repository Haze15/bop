import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: AmvPage(),
  ));
}

class AmvPage extends StatefulWidget {
  const AmvPage({super.key});
  @override
  State<AmvPage> createState() => _AmvPageState();
}

class _AmvPageState extends State<AmvPage> {
  late final WebViewController _c;

  @override
  void initState() {
    super.initState();
    PlatformWebViewControllerCreationParams params;
    if (WebViewPlatform.instance is WebKitWebViewPlatform) {
      params = WebKitWebViewControllerCreationParams(
        allowsInlineMediaPlayback: true,
        mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
      );
    } else {
      params = const PlatformWebViewControllerCreationParams();
    }
    _c = WebViewController.fromPlatformCreationParams(params)
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF0A0818))
      ..addJavaScriptChannel('Save', onMessageReceived: _save);
    rootBundle
        .loadString('assets/index.html')
        .then((h) => _c.loadHtmlString(h, baseUrl: 'https://bop.local/'));
  }

  Future<void> _save(JavaScriptMessage m) async {
    final i = m.message.indexOf('|');
    final name = m.message.substring(0, i);
    final bytes = base64Decode(m.message.substring(i + 1));
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/$name');
    await f.writeAsBytes(bytes);
    await Share.shareXFiles([XFile(f.path)],
        sharePositionOrigin: const Rect.fromLTWH(0, 0, 1, 1));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0818),
      body: SafeArea(child: WebViewWidget(controller: _c)),
    );
  }
}
