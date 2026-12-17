import 'dart:js' as js;
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> abrirLink(String url) async {
  if (kIsWeb) {
    // En Web, usar directamente la API del navegador
    js.context.callMethod('open', [url, '_blank']);
  } else {
    // En móvil, usar url_launcher
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}