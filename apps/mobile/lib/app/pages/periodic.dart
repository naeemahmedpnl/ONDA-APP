import 'dart:async';

import 'package:flutter/widgets.dart';

/// Rebuilds [builder] every [every] so relative labels ("2 min ago") age.
class PeriodicRebuild extends StatefulWidget {
  const PeriodicRebuild({
    super.key,
    required this.builder,
    this.every = const Duration(seconds: 30),
  });
  final WidgetBuilder builder;
  final Duration every;

  @override
  State<PeriodicRebuild> createState() => _PeriodicRebuildState();
}

class _PeriodicRebuildState extends State<PeriodicRebuild> {
  late final Timer _t = Timer.periodic(widget.every, (_) {
    if (mounted) setState(() {});
  });

  @override
  void initState() {
    super.initState();
    _t; // start
  }

  @override
  void dispose() {
    _t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}
