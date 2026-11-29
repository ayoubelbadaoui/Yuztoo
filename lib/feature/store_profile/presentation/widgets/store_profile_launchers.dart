// Phone / maps / website launchers used as explicit tap callbacks (W08 step 1).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> launchStorePhone(BuildContext context, String phone) async {
  final uri = Uri(scheme: 'tel', path: phone.replaceAll(' ', ''));
  if (!await launchUrl(uri)) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d\'ouvrir le téléphone')),
      );
    }
  }
}

Future<void> launchStoreMaps(BuildContext context, String address) async {
  final encoded = Uri.encodeComponent(address);
  // Try Google Maps first; fallback to Apple Maps on iOS.
  final geoUri = Uri.parse('geo:0,0?q=$encoded');
  final mapsUri = Uri.parse('https://maps.apple.com/?q=$encoded');
  if (!await launchUrl(geoUri, mode: LaunchMode.externalApplication)) {
    if (!await launchUrl(mapsUri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossible d\'ouvrir Maps')),
        );
      }
    }
  }
}

Future<void> launchStoreWebsite(BuildContext context, String url) async {
  final uri = Uri.tryParse(url.startsWith('http') ? url : 'https://$url');
  if (uri == null ||
      !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d\'ouvrir le site')),
      );
    }
  }
}
