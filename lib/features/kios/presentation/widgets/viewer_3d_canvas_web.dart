import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/material.dart';

class Viewer3DCanvas extends StatelessWidget {
  final Map<String, dynamic> modelConfig;

  const Viewer3DCanvas({super.key, required this.modelConfig});

  @override
  Widget build(BuildContext context) {
    final params = <String, String>{
      'type': (modelConfig['type'] ?? 'kiosk').toString(),
      'code': (modelConfig['code'] ?? 'A-04').toString(),
      'name': (modelConfig['name'] ?? 'Kios Wilis').toString(),
      'open': (modelConfig['open'] == true) ? '1' : '0',
      'tersedia': (modelConfig['tersedia'] == true) ? '1' : '0',
      'idx': (modelConfig['idx'] ?? 0).toString(),
      'selectedCode': (modelConfig['selectedCode'] ?? 'A-04').toString(),
    };
    final query = Uri(queryParameters: params).query;
    final src = 'assets/assets/html/viewer_3d.html?$query';

    return HtmlElementView.fromTagName(
      tagName: 'iframe',
      onElementCreated: (element) {
        final obj = element as JSObject;
        obj.setProperty('src'.toJS, src.toJS);
        final style = obj.getProperty('style'.toJS) as JSObject;
        style.setProperty('border'.toJS, 'none'.toJS);
        style.setProperty('width'.toJS, '100%'.toJS);
        style.setProperty('height'.toJS, '100%'.toJS);
      },
    );
  }
}
