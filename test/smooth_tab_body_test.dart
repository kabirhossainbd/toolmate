import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toolmate/core/widgets/smooth_tab_body.dart';

class _StatefulProbe extends StatefulWidget {
  final String label;
  final VoidCallback onInit;

  const _StatefulProbe({required this.label, required this.onInit});

  @override
  State<_StatefulProbe> createState() => _StatefulProbeState();
}

class _StatefulProbeState extends State<_StatefulProbe> {
  int count = 0;

  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => setState(() => count++),
      child: Center(child: Text('${widget.label}:$count')),
    );
  }
}

void main() {
  testWidgets('SmoothTabBody prewarms download tab, preserves state, and transitions cleanly',
      (tester) async {
    final initCounts = <int, int>{0: 0, 1: 0, 2: 0};
    var currentIndex = 0;
    late StateSetter setHostState;

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            setHostState = setState;
            return Scaffold(
              body: SmoothTabBody(
                currentIndex: currentIndex,
                prewarmIndices: const [1],
                children: [
                  _StatefulProbe(
                    label: 'home',
                    onInit: () => initCounts[0] = initCounts[0]! + 1,
                  ),
                  _StatefulProbe(
                    label: 'download',
                    onInit: () => initCounts[1] = initCounts[1]! + 1,
                  ),
                  _StatefulProbe(
                    label: 'music',
                    onInit: () => initCounts[2] = initCounts[2]! + 1,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );

    // Frame 1: only tab 0 is built initially; post-frame callback triggers prewarm of tab 1.
    expect(initCounts[0], 1);
    expect(initCounts[2], 0);
    await tester.pump();
    expect(initCounts[1], 1);
    expect(initCounts[2], 0);

    // Mutate state on tab 0.
    await tester.tap(find.text('home:0'));
    await tester.pump();
    expect(find.text('home:1'), findsOneWidget);

    // Switch to prewarmed download tab (1).
    setHostState(() => currentIndex = 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pumpAndSettle();
    expect(find.text('download:0'), findsOneWidget);
    expect(initCounts[1], 1);

    // Rapid switch: start going to tab 2, then interrupt mid-flight back to tab 0.
    setHostState(() => currentIndex = 2);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(initCounts[2], 1);

    setHostState(() => currentIndex = 0);
    await tester.pump();
    await tester.pumpAndSettle();

    // Tab 0 preserved its state and was never re-initialized.
    expect(find.text('home:1'), findsOneWidget);
    expect(initCounts[0], 1);
  });
}
