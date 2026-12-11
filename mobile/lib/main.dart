import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'wiremit_app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  for (final family in ['Figtree', 'BricolageGrotesque']) {
    LicenseRegistry.addLicense(() async* {
      final license = await rootBundle.loadString(
        'assets/google_fonts/$family-OFL.txt',
      );
      yield LicenseEntryWithLineBreaks([family], license);
    });
  }
  runApp(const WiremitApp());
}
