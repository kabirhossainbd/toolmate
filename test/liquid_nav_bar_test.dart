import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toolmate/core/widgets/liquid_nav_bar.dart';

void main() {
  testWidgets('LiquidNavBar lays out items and animates tab changes cleanly',
      (tester) async {
    var selected = 0;
    late StateSetter setHostState;

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            setHostState = setState;
            return Scaffold(
              bottomNavigationBar: LiquidNavBar(
                selectedIndex: selected,
                onItemSelected: (index) {
                  setState(() => selected = index);
                },
                items: const [
                  LiquidNavItem(
                    filledIcon: Icons.home,
                    outlinedIcon: Icons.home_outlined,
                  ),
                  LiquidNavItem(
                    filledIcon: Icons.download,
                    outlinedIcon: Icons.download_outlined,
                  ),
                  LiquidNavItem(
                    filledIcon: Icons.music_note,
                    outlinedIcon: Icons.music_note_outlined,
                  ),
                  LiquidNavItem(
                    filledIcon: Icons.settings,
                    outlinedIcon: Icons.settings_outlined,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );

    expect(find.byIcon(Icons.home), findsOneWidget);

    await tester.tap(find.byIcon(Icons.download_outlined));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Rapidly switch mid-animation to music tab.
    setHostState(() => selected = 2);
    await tester.pump();
    await tester.pumpAndSettle();

    expect(selected, 2);
    expect(find.byIcon(Icons.music_note), findsOneWidget);
  });
}
