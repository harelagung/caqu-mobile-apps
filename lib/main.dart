import 'package:caqu/app.dart';
import 'package:caqu/core/utils/date_format.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ensureDateFormatting();
  runApp(const ProviderScope(child: CaquApp()));
}
