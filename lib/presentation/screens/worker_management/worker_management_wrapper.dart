import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'worker_management_screen_riverpod.dart';

/// This is a wrapper class that helps transition from the old implementation
/// to the new Riverpod-based implementation.
/// 
/// It simply returns the new Riverpod implementation wrapped in a ProviderScope.
/// This allows us to gradually migrate the app without changing all the routes at once.
class WorkerManagementWrapper extends StatelessWidget {
  const WorkerManagementWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return const ProviderScope(
      child: WorkerManagementScreen(),
    );
  }
}
