import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class Viewer3DCanvas extends StatefulWidget {
  final Map<String, dynamic> modelConfig;

  const Viewer3DCanvas({super.key, required this.modelConfig});

  @override
  State<Viewer3DCanvas> createState() => _Viewer3DCanvasState();
}

class _Viewer3DCanvasState extends State<Viewer3DCanvas> {
  late final WebViewController _controller;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFFD3EBF9))
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (!mounted) return;
            setState(() => _loaded = true);
            _pushConfig();
          },
        ),
      )
      ..loadFlutterAsset('assets/html/viewer_3d.html');
  }

  @override
  void didUpdateWidget(covariant Viewer3DCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_loaded && oldWidget.modelConfig != widget.modelConfig) {
      _pushConfig();
    }
  }

  void _pushConfig() {
    final json = jsonEncode(widget.modelConfig);
    _controller.runJavaScript('if(window.setModel){window.setModel($json);}');
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        WebViewWidget(
          controller: _controller,
          gestureRecognizers: {
            Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new),
          },
        ),
        if (!_loaded)
          const Center(
            child: CircularProgressIndicator(),
          ),
      ],
    );
  }
}
