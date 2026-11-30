import 'package:flutter/widgets.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// « Version 1.0.12 · Yuztoo » from the installed build. Shows « Yuztoo »
/// alone until (or if) the version cannot be read. Replaces a hardcoded
/// « Version 1.0.0 » that never followed the store releases.
class AppVersionLabel extends StatelessWidget {
  const AppVersionLabel({super.key, required this.style});

  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (context, snapshot) {
        final version = snapshot.data?.version.trim() ?? '';
        return Text(
          version.isEmpty ? 'Yuztoo' : 'Version $version · Yuztoo',
          style: style,
        );
      },
    );
  }
}
