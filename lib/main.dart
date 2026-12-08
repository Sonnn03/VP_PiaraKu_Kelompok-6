import 'package:flutter/material.dart';

import 'package:afl_3/app/app.dart';
import 'package:afl_3/dependencies.dart';

Future<void> main() async {
  // Wajib sebelum memakai plugin (shared_preferences) sebelum runApp.
  WidgetsFlutterBinding.ensureInitialized();
  final dependencies = await Dependencies.create();
  runApp(PiaraKuApp(dependencies: dependencies));
}