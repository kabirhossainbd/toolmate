import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toolmate/features/video_downloader/widgets/downloader_motion_widgets.dart';

void main() {
  testWidgets('CustomAnimatedLoader, MotionProgressBar, MotionCircularProgress and AnimatedDialogShell render and animate cleanly',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: const [
              CustomAnimatedLoader(
                label: 'Fetching media...',
              ),
              MotionProgressBar(
                progress: 0.65,
                icon: Icons.bolt_rounded,
                leadingText: 'Downloading...',
                trailingText: '6.5 MB / 10.0 MB',
              ),
              MotionCircularProgress(
                progress: 0.65,
                subtitle: '2.1 MB/s',
              ),
              AnimatedDialogShell(
                child: Text('Animated Dialog Content'),
              ),
            ],
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Fetching media...'), findsOneWidget);
    expect(find.text('Downloading...'), findsOneWidget);
    expect(find.text('6.5 MB / 10.0 MB'), findsOneWidget);
    expect(find.text('65%'), findsOneWidget);
    expect(find.text('2.1 MB/s'), findsOneWidget);
    expect(find.text('Animated Dialog Content'), findsOneWidget);
  });
}
