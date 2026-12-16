import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:revnix_flutter/revnix_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('test.revnix/checkout');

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

  test('checkout forwards the arguments and returns the url', () async {
    MethodCall? received;
    final client = await clientAnswering((call) async {
      received = call;
      return 'https://checkout.stripe.com/c/pay/cs_1';
    });

    final url = await client.checkout(
      'pro.monthly',
      successUrl: 'https://example.com/ok',
      cancelUrl: 'https://example.com/no',
    );

    expect(url, 'https://checkout.stripe.com/c/pay/cs_1');
    expect(received!.method, 'checkout');
    expect(received!.arguments, {
      'productId': 'pro.monthly',
      'successUrl': 'https://example.com/ok',
      'cancelUrl': 'https://example.com/no',
    });
  });

  test('checkout refuses an empty argument before any call', () async {
    var calls = 0;
    final client = await clientAnswering((_) async {
      calls++;
      return null;
    });

    expect(
      () => client.checkout('', successUrl: 'https://a.co', cancelUrl: 'https://b.co'),
      throwsArgumentError,
    );
    expect(
      () => client.checkout('p', successUrl: '', cancelUrl: 'https://b.co'),
      throwsArgumentError,
    );
    expect(
      () => client.checkout('p', successUrl: 'https://a.co', cancelUrl: ''),
      throwsArgumentError,
    );
    expect(calls, 0);
  });

  test('a 409 surfaces as a RevnixPurchaseBlockedException with the server message', () async {
    final client = await clientAnswering((_) async => throw PlatformException(
          code: 'purchase_blocked',
          message: 'This customer already has this plan.',
          details: {'status': 409, 'isRetryable': false},
        ));

    expect(
      () => client.checkout('p',
          successUrl: 'https://a.co', cancelUrl: 'https://b.co'),
      throwsA(isA<RevnixPurchaseBlockedException>()
          .having((e) => e.message, 'message',
              'This customer already has this plan.')),
    );
  });
}
