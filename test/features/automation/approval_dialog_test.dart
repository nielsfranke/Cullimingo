import 'package:cullimingo/features/automation/presentation/approval_dialog.dart';
import 'package:cullimingo/features/automation/presentation/automation_bridge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const request = ApprovalRequest(
    title: 'Upload to ContactSheet?',
    lines: ['From: shoot, 2 photo(s)'],
    confirmLabel: 'Upload 2',
  );

  Future<Future<bool>> open(WidgetTester tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            ctx = context;
            return const SizedBox();
          },
        ),
      ),
    );
    final result = showApprovalDialog(
      ctx,
      request,
      timeout: const Duration(seconds: 5),
    );
    await tester.pumpAndSettle();
    return result;
  }

  testWidgets('confirm in time says yes', (tester) async {
    final result = await open(tester);
    await tester.tap(find.text('Upload 2'));
    await tester.pumpAndSettle();
    expect(await result, isTrue);
  });

  testWidgets('decline says no', (tester) async {
    final result = await open(tester);
    await tester.tap(find.text('Decline'));
    await tester.pumpAndSettle();
    expect(await result, isFalse);
  });

  testWidgets('nobody answers: closed and declined at the deadline', (
    tester,
  ) async {
    final result = await open(tester);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.text('Upload 2'), findsNothing);
    expect(await result, isFalse);
  });
}
