import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:revnix_flutter/revnix_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('test.revnix/redeem');

  Future<RevnixClient> clientAnswering(
    Future<Object?> Function(MethodCall call) handler,
  ) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'configure') return null;
      return handler(call);
    });
    return RevnixClient.configure(
      apiKey: 'rvx_pk_test',
      baseUrl: 'https://x.convex.site',
      channel: channel,
    );
  }

  test('redeemWebPurchase forwards the link and returns the answer', () async {
    MethodCall? received;
    final client = await clientAnswering((call) async {
      received = call;
      return true;
    });

    final redeemed = await client.redeemWebPurchase('myapp://open?revnix_web=rvx_web_1');

    expect(redeemed, isTrue);
    expect(received!.method, 'redeemWebPurchase');
    expect(received!.arguments, {'linkOrCode': 'myapp://open?revnix_web=rvx_web_1'});
  });

  test('a link without a code comes back false', () async {
    final client = await clientAnswering((_) async => false);
    expect(await client.redeemWebPurchase('myapp://open'), isFalse);
  });

  test('a 409 surfaces as a RevnixPurchaseBlockedException', () async {
    final client = await clientAnswering((_) async => throw PlatformException(
          code: 'purchase_blocked',
          message: 'This web purchase is already linked to another account.',
          details: {'status': 409, 'isRetryable': false},
        ));

    expect(
      () => client.redeemWebPurchase('rvx_web_1'),
      throwsA(isA<RevnixPurchaseBlockedException>()),
    );
  });
}
