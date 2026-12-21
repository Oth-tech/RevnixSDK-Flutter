import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:revnix_flutter/revnix_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('test.revnix/customer_center');
  late List<MethodCall> calls;

  Future<RevnixClient> clientAnswering(
    Future<Object?> Function(MethodCall call) handler,
  ) {
    calls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'configure') return null;
      calls.add(call);
      return handler(call);
    });
    return RevnixClient.configure(
      apiKey: 'rvx_pk_test',
      baseUrl: 'https://x.convex.site',
      channel: channel,
    );
  }

  List<Object?> tracked() => [
        for (final c in calls)
          if (c.method == 'track') (c.arguments as Map)['event'],
      ];

  int count(String method) => calls.where((c) => c.method == method).length;

  group('channel', () {
    test('cancelReasons decodes the list', () async {
      final client = await clientAnswering((_) async => [
            {'id': 'too_expensive', 'label': 'Too expensive', 'placementKey': 'save'},
            {'id': 'other', 'label': 'Other', 'placementKey': null},
          ]);

      final reasons = await client.cancelReasons();

      expect(calls.single.method, 'cancelReasons');
      expect(reasons.map((r) => (r.id, r.label, r.placementKey)), [
        ('too_expensive', 'Too expensive', 'save'),
        ('other', 'Other', null),
      ]);
    });

    test('cancelReasons gives an empty list on failure', () async {
      final client = await clientAnswering(
          (_) async => throw PlatformException(code: 'network'));

      expect(await client.cancelReasons(), isEmpty);
    });

    test('showManageSubscriptions returns the native answer', () async {
      final client = await clientAnswering((_) async => true);

      expect(await client.showManageSubscriptions(), isTrue);
      expect(calls.single.method, 'showManageSubscriptions');
    });

    test('canReplaceWith forwards the product ids and fails closed', () async {
      var client = await clientAnswering((_) async => true);
      expect(await client.canReplaceWith(['pro.monthly']), isTrue);
      expect(calls.single.arguments, {
        'productIds': ['pro.monthly'],
      });

      client = await clientAnswering(
          (_) async => throw PlatformException(code: 'unknown'));
      expect(await client.canReplaceWith(['pro.monthly']), isFalse);
    });

    test('purchase sends replace only when asked', () async {
      final client = await clientAnswering((_) async => null);

      await client.purchase('pro.monthly', replace: true);
      await client.purchase('pro.monthly');

      expect(calls[0].arguments, {'productId': 'pro.monthly', 'replace': true});
      expect(calls[1].arguments, {'productId': 'pro.monthly'});
    });
  });

  group('RevnixCustomerCenter', () {
    Map<String, Object?> withSource(String kind) => {
          'customerId': 'cus_1',
          'cursor': 5,
          'entitlements': [
            {
              'entitlementId': 'pro',
              'isActive': true,
              'expiresAt': 1893456000000,
              'sources': [
                {'kind': kind, 'key': 'pro.monthly', 'isActive': true},
              ],
            },
          ],
        };
    final subscribed = withSource('subscription');
    final resolution = {
      'status': 'ok',
      'placementKey': 'save',
      'revision': 1,
      'offering': {
        'offeringId': 'o',
        'displayName': 'Save',
        'packages': [
          {'packageId': 'yearly', 'productId': 'pro.yearly'},
        ],
      },
      'paywall': {
        'paywallId': 'pw_1',
        'name': 'Save',
        'config': {
          'template': 'focus',
          'headline': 'Stay for less',
          'ctaLabel': 'Take the offer',
        },
      },
    };

    var closed = 0;

    Future<void> open(
      WidgetTester tester, {
      Future<Object?> Function()? purchase,
      Future<Object?> Function()? restore,
      List<Object?>? reasons,
      bool canReplace = true,
      Map<String, Object?>? entitlements,
      Future<Object?> Function()? placement,
      Future<List<RevnixPaywallPackage>> Function(PlacementResolution)?
          packages,
      Future<Object?> Function()? reasonsLoader,
      bool cupertino = false,
    }) async {
      closed = 0;
      final client = await clientAnswering((call) async {
        switch (call.method) {
          case 'entitlements':
          case 'waitForEntitlements':
            return entitlements ?? subscribed;
          case 'cancelReasons':
            if (reasonsLoader != null) return reasonsLoader();
            return reasons ??
                [
                  {'id': 'too_expensive', 'label': 'Too expensive', 'placementKey': 'save'},
                  {'id': 'other', 'label': 'Something else'},
                ];
          case 'resolvePlacement':
            return placement != null ? placement() : resolution;
          case 'canReplaceWith':
            return canReplace;
          case 'showManageSubscriptions':
            return true;
          case 'purchase':
            return purchase!();
          case 'restore':
            return restore!();
        }
        return null;
      });
      final center = RevnixCustomerCenter(
        client: client,
        onClose: () => closed++,
        packages: packages ??
            (_) async => const [
                  RevnixPaywallPackage(
                    packageId: 'yearly',
                    title: 'Yearly',
                    priceLabel: r'$29.99',
                  ),
                ],
      );
      await tester.pumpWidget(
        cupertino
            ? CupertinoApp(home: center)
            : MaterialApp(home: center),
      );
      await tester.pumpAndSettle();
    }

    Future<void> tap(WidgetTester tester, String text) async {
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    testWidgets('lists the cancel reasons with Back', (tester) async {
      await open(tester);
      expect(find.text('pro'), findsOneWidget);
      expect(find.textContaining('Active until'), findsOneWidget);

      await tap(tester, 'Cancel subscription');

      expect(find.text('Why do you want to cancel?'), findsOneWidget);
      expect(find.text('Too expensive'), findsOneWidget);
      expect(find.text('Something else'), findsOneWidget);
      expect(find.text('Back'), findsOneWidget);
      expect(tracked(), ['cancel_started']);
    });

    testWidgets('buying the offer replaces the plan and says thanks',
        (tester) async {
      await open(tester, purchase: () async => {
            'eventId': 'evt_1',
            'seq': 6,
            'duplicate': false,
            'customerId': 'cus_1',
          });
      await tap(tester, 'Cancel subscription');
      await tap(tester, 'Too expensive');

      expect(find.text('Stay for less'), findsOneWidget);
      final check = calls.singleWhere((c) => c.method == 'canReplaceWith');
      expect(check.arguments, {
        'productIds': ['pro.yearly'],
      });

      await tap(tester, 'Take the offer');

      final purchase = calls.singleWhere((c) => c.method == 'purchase');
      expect(purchase.arguments, {'productId': 'pro.yearly', 'replace': true});
      expect(find.text('Thanks for staying.'), findsOneWidget);
      expect(tracked(), [
        'cancel_started',
        'cancel_reason_too_expensive',
        'cancel_saved_too_expensive',
      ]);
      expect(count('showManageSubscriptions'), 0);

      await tap(tester, 'Done');
      expect(closed, 1);
    });

    testWidgets('replace_refused goes to the store page', (tester) async {
      await open(tester,
          purchase: () async => throw PlatformException(
                code: 'replace_refused',
                details: {'isRetryable': false},
              ));
      await tap(tester, 'Cancel subscription');
      await tap(tester, 'Too expensive');
      await tap(tester, 'Take the offer');

      expect(tracked().last, 'cancel_left_too_expensive');
      expect(count('showManageSubscriptions'), 1);
      expect(closed, 1);
    });

    testWidgets('another purchase failure stays on the offer', (tester) async {
      await open(tester,
          purchase: () async => throw PlatformException(code: 'store_error'));
      await tap(tester, 'Cancel subscription');
      await tap(tester, 'Too expensive');
      await tap(tester, 'Take the offer');

      expect(find.text('Stay for less'), findsOneWidget);
      expect(tracked().last, 'cancel_reason_too_expensive');
      expect(closed, 0);
    });

    testWidgets('closing the offer twice leaves once', (tester) async {
      await open(tester);
      await tap(tester, 'Cancel subscription');
      await tap(tester, 'Too expensive');

      await tester.tap(find.text('\u00d7'));
      await tester.tap(find.text('\u00d7'));
      await tester.pumpAndSettle();

      expect(
        tracked().where((e) => e == 'cancel_left_too_expensive').length,
        1,
      );
      expect(count('showManageSubscriptions'), 1);
      expect(closed, 1);
    });

    testWidgets('a reason without a placement leaves at once', (tester) async {
      await open(tester);
      await tap(tester, 'Cancel subscription');
      await tester.tap(find.text('Something else'));
      await tester.tap(find.text('Something else'));
      await tester.pumpAndSettle();

      expect(tracked(), [
        'cancel_started',
        'cancel_reason_other',
        'cancel_left_other',
      ]);
      expect(count('resolvePlacement'), 0);
      expect(closed, 1);
    });

    testWidgets('a double tap on Cancel subscription starts once',
        (tester) async {
      await open(tester);
      final at = tester.getCenter(find.text('Cancel subscription'));
      for (var i = 0; i < 2; i++) {
        tester.binding.handlePointerEvent(PointerDownEvent(pointer: i + 1, position: at));
        tester.binding.handlePointerEvent(PointerUpEvent(pointer: i + 1, position: at));
      }
      await tester.pumpAndSettle();

      expect(tracked(), ['cancel_started']);
      expect(count('cancelReasons'), 1);
    });

    testWidgets('closing the offer waits for a pending purchase',
        (tester) async {
      final pending = Completer<Object?>();
      await open(tester, purchase: () => pending.future);
      await tap(tester, 'Cancel subscription');
      await tap(tester, 'Too expensive');
      await tester.tap(find.text('Take the offer'));
      await tester.pump();

      await tester.tap(find.text('\u00d7'));
      await tester.pump();
      expect(tracked(), isNot(contains('cancel_left_too_expensive')));
      expect(closed, 0);

      pending.completeError(PlatformException(code: 'store_error'));
      await tester.pumpAndSettle();
      await tap(tester, '\u00d7');

      expect(
        tracked().where((e) => e == 'cancel_left_too_expensive').length,
        1,
      );
      expect(count('showManageSubscriptions'), 1);
      expect(closed, 1);
    });

    testWidgets('no reasons goes to the store page', (tester) async {
      await open(tester, reasons: const []);
      await tap(tester, 'Cancel subscription');

      expect(count('showManageSubscriptions'), 1);
      expect(closed, 1);
    });

    testWidgets('a plan that cannot be replaced leaves without a paywall',
        (tester) async {
      await open(tester, canReplace: false);
      await tap(tester, 'Cancel subscription');
      await tap(tester, 'Too expensive');

      expect(find.text('Stay for less'), findsNothing);
      expect(tracked().last, 'cancel_left_too_expensive');
      expect(count('showManageSubscriptions'), 1);
      expect(closed, 1);
    });

    testWidgets('a Cupertino host renders the expiry date', (tester) async {
      await open(tester, cupertino: true);

      expect(tester.takeException(), isNull);
      expect(find.textContaining('Active until'), findsOneWidget);
    });

    final leaveCases = <String, Future<void> Function(WidgetTester)>{
      'no paywall on the resolution': (t) => open(t,
          placement: () async =>
              Map<String, Object?>.from(resolution)..remove('paywall')),
      'no packages': (t) => open(t, packages: (_) async => const []),
      'resolvePlacement throws': (t) =>
          open(t, placement: () async => throw PlatformException(code: 'x')),
      'the host packages() throws': (t) =>
          open(t, packages: (_) async => throw StateError('x')),
    };
    for (final entry in leaveCases.entries) {
      testWidgets('leaves with ${entry.key}', (tester) async {
        await entry.value(tester);
        await tap(tester, 'Cancel subscription');
        await tap(tester, 'Too expensive');

        expect(find.text('Stay for less'), findsNothing);
        expect(
          tracked().where((e) => e == 'cancel_left_too_expensive').length,
          1,
        );
        expect(count('showManageSubscriptions'), 1);
        expect(count('canReplaceWith'), 0);
        expect(count('purchase'), 0);
        expect(closed, 1);
      });
    }

    testWidgets('a purchase that returns null stays on the offer',
        (tester) async {
      await open(tester, purchase: () async => null);
      await tap(tester, 'Cancel subscription');
      await tap(tester, 'Too expensive');
      await tap(tester, 'Take the offer');

      expect(find.text('Stay for less'), findsOneWidget);
      expect(tracked().any((e) => e.toString().startsWith('cancel_saved_')),
          isFalse);
      expect(closed, 0);
    });

    for (final kind in ['lifetime', 'non_subscription']) {
      testWidgets('a $kind entitlement has no Cancel button', (tester) async {
        await open(tester, entitlements: withSource(kind));

        expect(find.text('pro'), findsOneWidget);
        expect(find.text('Cancel subscription'), findsNothing);
      });
    }

    testWidgets('a double tap on the offer button buys once', (tester) async {
      final pending = Completer<Object?>();
      await open(tester, purchase: () => pending.future);
      await tap(tester, 'Cancel subscription');
      await tap(tester, 'Too expensive');
      final at = tester.getCenter(find.text('Take the offer'));
      for (var i = 0; i < 2; i++) {
        tester.binding.handlePointerEvent(PointerDownEvent(pointer: i + 1, position: at));
        tester.binding.handlePointerEvent(PointerUpEvent(pointer: i + 1, position: at));
      }
      await tester.pump();

      expect(count('purchase'), 1);
      pending.complete(null);
      await tester.pumpAndSettle();
    });

    testWidgets('a double tap on Restore restores once', (tester) async {
      final pending = Completer<Object?>();
      await open(tester, restore: () => pending.future);
      final at = tester.getCenter(find.text('Restore purchases'));
      for (var i = 0; i < 2; i++) {
        tester.binding.handlePointerEvent(PointerDownEvent(pointer: i + 1, position: at));
        tester.binding.handlePointerEvent(PointerUpEvent(pointer: i + 1, position: at));
      }
      await tester.pump();

      expect(count('restore'), 1);
      pending.complete(0);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('closing right after replace_refused leaves once',
        (tester) async {
      await open(tester,
          purchase: () async => throw PlatformException(
                code: 'replace_refused',
                details: {'isRetryable': false},
              ));
      await tap(tester, 'Cancel subscription');
      await tap(tester, 'Too expensive');
      await tester.tap(find.text('Take the offer'));
      await tester.pump();
      await tester.tap(find.text('\u00d7'));
      await tester.pumpAndSettle();

      expect(
        tracked().where((e) => e == 'cancel_left_too_expensive').length,
        1,
      );
      expect(count('showManageSubscriptions'), 1);
    });

    testWidgets('unmounting mid-flow never closes', (tester) async {
      final pending = Completer<Object?>();
      await open(tester, reasonsLoader: () => pending.future);
      await tester.tap(find.text('Cancel subscription'));
      await tester.pump();

      await tester.pumpWidget(const SizedBox());
      pending.complete(const []);
      await tester.pumpAndSettle();

      expect(closed, 0);
      expect(count('showManageSubscriptions'), 0);
    });

    testWidgets('Back returns to the main screen', (tester) async {
      await open(tester);
      await tap(tester, 'Cancel subscription');
      await tap(tester, 'Back');

      expect(find.text('Your subscription'), findsOneWidget);
      expect(find.text('Cancel subscription'), findsOneWidget);
      expect(closed, 0);
    });

    testWidgets('restore with nothing found says so', (tester) async {
      await open(tester, restore: () async => 0);
      await tap(tester, 'Restore purchases');

      expect(find.text('Nothing to restore.'), findsOneWidget);
      expect(count('waitForEntitlements'), 0);

      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Nothing to restore.'), findsNothing);
    });

    testWidgets('restore that throws says it failed', (tester) async {
      await open(tester,
          restore: () async => throw PlatformException(code: 'store_error'));
      await tap(tester, 'Restore purchases');

      expect(find.text('Could not restore purchases.'), findsOneWidget);
    });

    testWidgets('restore that finds purchases waits for the next cursor',
        (tester) async {
      await open(tester, restore: () async => 2);
      await tap(tester, 'Restore purchases');

      expect(find.text('Purchases restored.'), findsOneWidget);
      final wait = calls.singleWhere((c) => c.method == 'waitForEntitlements');
      expect(wait.arguments, {'seq': 6});
    });
  });
}
