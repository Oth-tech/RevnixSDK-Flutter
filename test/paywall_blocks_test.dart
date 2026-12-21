// Designed-paywall tests.
//
// The block document is authored by a dashboard that ships independently of
// this SDK and reaches the app over the network, so the emphasis here is the
// two guarantees an app cannot be patched into later: a document from a NEWER
// dashboard still parses AND still renders, and a tag with no data behind it
// never resolves to a price the store will not charge.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:revnix_flutter/revnix_flutter.dart';

void main() {
  const palette = {
    'version': 1,
    'background': '#101014',
    'textColor': '#F5F7FA',
    'accent': '#6478ff',
    'accentInk': '#0B0D10',
  };

  Map<String, Object?> docWith(List<Object?> blocks, [Map<String, Object?> extra = const {}]) =>
      {...palette, ...extra, 'blocks': blocks};

  const annual = RevnixPaywallPackage(
    packageId: 'annual',
    title: 'Annual',
    priceLabel: r'$59.99',
    period: 'annual',
    amountMinor: 5999,
    currency: 'USD',
  );
  const monthly = RevnixPaywallPackage(
    packageId: 'monthly',
    title: 'Monthly',
    priceLabel: r'$9.99',
    period: 'monthly',
    amountMinor: 999,
    currency: 'USD',
  );
  const packages = [annual, monthly];

  Widget host(
    PaywallBlockDoc doc, {
    void Function(String)? onPurchase,
    VoidCallback? onRestore,
    void Function(String)? onSelect,
    VoidCallback? onClose,
    String? selectedPackageId = 'annual',
  }) =>
      MaterialApp(
        home: Scaffold(
          body: RevnixPaywallBlockScreen(
            ctx: BlockRenderContext(
              doc: doc,
              packages: packages,
              selectedPackageId: selectedPackageId,
              onPurchase: onPurchase ?? (_) {},
              onSelect: onSelect ?? (_) {},
              onRestore: onRestore,
              onClose: onClose,
            ),
          ),
        ),
      );

  group('document parsing', () {
    test('parses all nine block types', () {
      final doc = PaywallBlockDoc.parse(
        docWith([
          {'id': 't', 'type': 'text', 'text': 'Headline'},
          {'id': 'i', 'type': 'image', 'placeholder': 'hero'},
          {
            'id': 'l',
            'type': 'list',
            'items': [
              {'title': 'Offline downloads'},
            ],
          },
          {'id': 'p', 'type': 'products'},
          {'id': 'b', 'type': 'button', 'label': 'Continue'},
          {'id': 'k', 'type': 'links'},
          {'id': 'n', 'type': 'line'},
          {'id': 's', 'type': 'spacer', 'flex': true},
          {
            'id': 'c',
            'type': 'card',
            'layout': 'row',
            'children': [
              {'id': 'c1', 'type': 'text', 'text': 'in'},
            ],
          },
        ]),
      );
      expect(doc, isNotNull);
      expect(doc!.blocks, hasLength(9));
      expect(doc.blocks[0], isA<TextBlock>());
      expect(doc.blocks[1], isA<ImageBlock>());
      expect((doc.blocks[2] as ListBlock).items.first.title, 'Offline downloads');
      expect(doc.blocks[3], isA<ProductsBlock>());
      expect((doc.blocks[4] as ButtonBlock).label, 'Continue');
      expect(doc.blocks[5], isA<LinksBlock>());
      expect(doc.blocks[6], isA<LineBlock>());
      expect((doc.blocks[7] as SpacerBlock).flex, isTrue);
      expect((doc.blocks[8] as CardBlock).layout, 'row');
    });

    test('parses the four container layouts', () {
      for (final layout in ['column', 'row', 'stack', 'grid']) {
        final doc = PaywallBlockDoc.parse(
          docWith([
            {'id': 'c', 'type': 'card', 'layout': layout, 'children': <Object?>[]},
          ]),
        );
        expect((doc!.blocks.first as CardBlock).layout, layout);
      }
    });

    test('anything that is not a document returns null so the classic layout renders', () {
      expect(PaywallBlockDoc.parse(null), isNull);
      expect(PaywallBlockDoc.parse('blocks'), isNull);
      expect(PaywallBlockDoc.parse(42), isNull);
      expect(PaywallBlockDoc.parse(const <Object?>[]), isNull);
      expect(PaywallBlockDoc.parse(const <String, Object?>{}), isNull);
      expect(PaywallBlockDoc.parse(docWith(const [])), isNull,
          reason: 'a document with no blocks is not a design');
      expect(PaywallBlockDoc.parse({...palette, 'blocks': 'nope'}), isNull);
    });

    test('a document missing its palette still parses on defaults', () {
      // Losing one colour must not lose the design.
      final doc = PaywallBlockDoc.parse({
        'version': 1,
        'blocks': [
          {'id': 't', 'type': 'text', 'text': 'x'},
        ],
      });
      expect(doc, isNotNull);
      expect(doc!.background, '#000000');
      expect(doc.accent, '#6478ff');
    });

    test('a layered background reduces to its ground colour', () {
      // The dashboard's ground field is `color`. This test used to assert
      // `ground` — the name of the RESOLVED layer, which no writer has ever
      // emitted — and that is precisely why the black-screen bug shipped: the
      // wrong contract was green.
      final doc = PaywallBlockDoc.parse({
        'version': 1,
        'background': {
          'color': '#0B0D10',
          'image': {'url': 'https://x/y.jpg'},
        },
        'textColor': '#fff',
        'accent': '#6478ff',
        'accentInk': '#000',
        'blocks': [
          {'id': 't', 'type': 'text', 'text': 'x'},
        ],
      });
      expect(doc!.background, '#0B0D10');
    });

    test('a legacy ground key is still honoured so no published document breaks', () {
      final doc = PaywallBlockDoc.parse({
        'version': 1,
        'background': {'ground': '#0B0D10'},
        'textColor': '#fff',
        'accent': '#6478ff',
        'accentInk': '#000',
        'blocks': [
          {'id': 't', 'type': 'text', 'text': 'x'},
        ],
      });
      expect(doc!.background, '#0B0D10');
    });

    test('color wins over ground when a document somehow carries both', () {
      final doc = PaywallBlockDoc.parse({
        'version': 1,
        'background': {'color': '#111820', 'ground': '#FF0000'},
        'textColor': '#fff',
        'accent': '#6478ff',
        'accentInk': '#000',
        'blocks': [
          {'id': 't', 'type': 'text', 'text': 'x'},
        ],
      });
      expect(doc!.background, '#111820');
    });

    test('a malformed tree never costs the whole config', () {
      // The critical degradation: if `blocks` cannot be read, the app must
      // still get a classic paywall it can sell from — never nothing.
      final config = PaywallConfig.fromMap(const {
        'template': 'focus',
        'headline': 'Go Pro',
        'ctaLabel': 'Continue',
        'features': <Object?>[],
        'blocks': 'this is not a document',
      });
      expect(config.headline, 'Go Pro');
      expect(PaywallBlockDoc.parse(config.blocks), isNull);
    });

    test('a config without blocks parses unchanged', () {
      final config = PaywallConfig.fromMap(const {
        'template': 'minimal',
        'headline': 'Go Pro',
        'ctaLabel': 'Start',
        'features': <Object?>[],
      });
      expect(config.blocks, isNull);
      expect(config.template, 'minimal');
    });
  });

  group('an app cannot be patched, so nothing may break the screen', () {
    test('an unknown block type parses as UnknownBlock and keeps its siblings', () {
      final doc = PaywallBlockDoc.parse(
        docWith([
          {'id': 'a', 'type': 'text', 'text': 'before'},
          {'id': 'x', 'type': 'hologram', 'spin': true},
          {'id': 'b', 'type': 'text', 'text': 'after'},
        ]),
      );
      expect(doc!.blocks, hasLength(3));
      expect(doc.blocks[1], isA<UnknownBlock>());
    });

    testWidgets('an unknown block type is skipped and its siblings still render', (tester) async {
      final doc = PaywallBlockDoc.parse(
        docWith([
          {'id': 'a', 'type': 'text', 'text': 'before'},
          {'id': 'x', 'type': 'hologram'},
          {'id': 'b', 'type': 'text', 'text': 'after'},
        ]),
      );
      await tester.pumpWidget(host(doc!));
      expect(find.text('before'), findsOneWidget);
      expect(find.text('after'), findsOneWidget);
    });

    testWidgets('an unknown container layout falls back to a column', (tester) async {
      final doc = PaywallBlockDoc.parse(
        docWith([
          {
            'id': 'c',
            'type': 'card',
            'layout': 'masonry',
            'children': [
              {'id': 'k', 'type': 'text', 'text': 'kept'},
            ],
          },
        ]),
      );
      await tester.pumpWidget(host(doc!));
      expect(find.text('kept'), findsOneWidget);
      expect(find.byType(Column), findsWidgets);
    });

    test('an unknown style field is ignored and the known ones survive', () {
      final doc = PaywallBlockDoc.parse(
        docWith([
          {
            'id': 't',
            'type': 'text',
            'text': 'x',
            'style': {'fontSize': 22, 'teleport': 'yes', 'radius': 8},
          },
        ]),
      );
      final style = (doc!.blocks.first as TextBlock).style!;
      expect(style.fontSize, 22);
      expect(style.radius, 8);
    });

    test('a style field of an unexpected type costs only that field', () {
      final doc = PaywallBlockDoc.parse(
        docWith([
          {
            'id': 't',
            'type': 'text',
            'text': 'x',
            'style': {'fontSize': 'huge', 'radius': 8},
          },
        ]),
      );
      final style = (doc!.blocks.first as TextBlock).style!;
      expect(style.fontSize, isNull);
      expect(style.radius, 8);
    });

    test('a malformed block parses as UnknownBlock rather than throwing', () {
      final doc = PaywallBlockDoc.parse(
        docWith([
          'not-a-block',
          {'id': 'a', 'type': 'text', 'text': 'survivor'},
        ]),
      );
      expect(doc!.blocks.first, isA<UnknownBlock>());
      expect((doc.blocks[1] as TextBlock).text, 'survivor');
    });

    testWidgets('a plan card whose package the offering does not reach is dropped', (tester) async {
      final doc = PaywallBlockDoc.parse(
        docWith([
          {
            'id': 'c',
            'type': 'card',
            'packageIndex': 7,
            'children': [
              {'id': 'k', 'type': 'text', 'text': '{price}'},
            ],
          },
        ]),
      );
      await tester.pumpWidget(host(doc!));
      expect(find.text('{price}'), findsNothing);
    });
  });

  group('tag variables', () {
    test('price comes from the store, never from the design', () {
      expect(revnixResolveTags('{price}', annual, packages), r'$59.99');
      expect(revnixResolveTags('{title} — {price}', annual, packages), r'Annual — $59.99');
      expect(revnixResolveTags('every {period}', monthly, packages), 'every month');
      expect(revnixResolveTags('{price}/{period_short}', annual, packages), r'$59.99/yr');
    });

    test('a tag with no data behind it stays visible', () {
      // No period and no money: a guess would be a price the store will not
      // charge, so the tag must remain on screen instead.
      const bare = RevnixPaywallPackage(packageId: 'x', title: 'Pro', priceLabel: r'$1');
      expect(revnixResolveTags('{price_per_month}', bare, const [bare]), '{price_per_month}');
      expect(revnixResolveTags('{save_percent}', bare, const [bare]), '{save_percent}');
      expect(revnixResolveTags('{period}', bare, const [bare]), '{period}');
    });

    test('an unknown tag is left in place', () {
      expect(revnixResolveTags('{quantum_discount}', annual, packages), '{quantum_discount}');
    });

    test('saving is computed against the dearest plan', () {
      expect(revnixResolveTags('{save_percent}', annual, packages), '50%');
      // The dearest plan has nothing to beat, so its saving stays unresolved.
      expect(revnixResolveTags('{save_percent}', monthly, packages), '{save_percent}');
    });

    test('the per-month price borrows the format the store used', () {
      // $59.99/yr is $5.00 a month, and the substituted figure keeps the
      // store's own symbol and placement.
      expect(revnixResolveTags('{price_per_month}', annual, packages), r'$5');
    });

    test('currencies without a minor unit are not divided by a hundred', () {
      expect(revnixMinorUnits('JPY'), 1);
      expect(revnixMinorUnits('USD'), 100);
      expect(revnixMinorUnits('KWD'), 1000, reason: 'the Gulf currencies have three decimals');
      const yen = RevnixPaywallPackage(
        packageId: 'y',
        title: 'Year',
        priceLabel: '¥12,000',
        period: 'annual',
        amountMinor: 12000,
        currency: 'JPY',
      );
      // 12,000 yen a year is 1,000 a month — not 10.
      expect(revnixResolveTags('{price_per_month}', yen, const [yen]), contains('1,000'));
    });

    test('an unclosed brace is left alone rather than eating the rest of the copy', () {
      expect(revnixResolveTags('Save {price on this', annual, packages), 'Save {price on this');
    });

    test('text with no tags and a null package are untouched', () {
      expect(revnixResolveTags('Train smarter', annual, packages), 'Train smarter');
      expect(revnixResolveTags('{price}', null, packages), '{price}');
    });

    testWidgets('tags render inside a repeated plan card, one package each', (tester) async {
      final doc = PaywallBlockDoc.parse(
        docWith([
          {
            'id': 'c',
            'type': 'card',
            'repeat': 'packages',
            'children': [
              {'id': 'k', 'type': 'text', 'text': '{title} {price}'},
            ],
          },
        ]),
      );
      await tester.pumpWidget(host(doc!));
      expect(find.text(r'Annual $59.99'), findsOneWidget);
      expect(find.text(r'Monthly $9.99'), findsOneWidget);
    });
  });

  group('style values', () {
    test('proportional and auto values survive parsing', () {
      final doc = PaywallBlockDoc.parse(
        docWith([
          {
            'id': 't',
            'type': 'text',
            'text': 'x',
            'style': {
              'height': '78%',
              'top': '50%',
              'left': 24,
              'marginTop': 'auto',
              'aspectRatio': '16/9',
              'basis': 250,
            },
          },
        ]),
      );
      final style = (doc!.blocks.first as TextBlock).style!;
      expect(style.height!.fraction, closeTo(0.78, 1e-9));
      expect(style.height!.px, isNull, reason: 'a percentage has no fixed pixel value');
      expect(style.top!.fraction, closeTo(0.5, 1e-9));
      expect(style.left!.px, 24);
      expect(style.marginTop!.isAuto, isTrue);
      expect(style.aspectRatio!.ratio, closeTo(16 / 9, 1e-9));
      expect(style.basis, 250);
    });

    test('per-side borders, flex, shrink and wrap parse', () {
      final doc = PaywallBlockDoc.parse(
        docWith([
          {
            'id': 't',
            'type': 'text',
            'text': 'x',
            'style': {
              'borderTop': '2px solid @accent',
              'borderBottom': '1px solid @text/12',
              'flex': 1,
              'shrink': 0,
              'wrap': true,
              'selfAlign': 'start',
            },
          },
        ]),
      );
      final style = (doc!.blocks.first as TextBlock).style!;
      expect(style.borderTop, '2px solid @accent');
      expect(style.borderBottom, '1px solid @text/12');
      expect(style.flex, 1);
      expect(style.shrink, 0);
      expect(style.wrap, isTrue);
      expect(style.selfAlign, 'start');
    });

    test('selected style merges over the base style', () {
      final doc = PaywallBlockDoc.parse(
        docWith([
          {
            'id': 'c',
            'type': 'card',
            'repeat': 'packages',
            'style': {'radius': 16, 'fill': '#111'},
            'selectedStyle': {'fill': '@accent/12'},
            'children': <Object?>[],
          },
        ]),
      );
      final card = doc!.blocks.first as CardBlock;
      final merged = (card.style ?? const BlockStyle()).merging(card.selectedStyle);
      expect(merged.fill, '@accent/12', reason: 'the selected style wins where it sets a field');
      expect(merged.radius, 16, reason: 'and the base style survives where it does not');
    });

    test('grid track list and column count both parse', () {
      final doc = PaywallBlockDoc.parse(
        docWith([
          {'id': 'g1', 'type': 'card', 'layout': 'grid', 'columns': 3, 'children': <Object?>[]},
          {
            'id': 'g2',
            'type': 'card',
            'layout': 'grid',
            'gridColumns': '1fr 60px',
            'children': <Object?>[],
          },
        ]),
      );
      expect((doc!.blocks[0] as CardBlock).columns, 3);
      expect((doc.blocks[1] as CardBlock).gridColumns, '1fr 60px');
    });
  });

  group('palette tokens', () {
    test('tokens resolve against the screen palette', () {
      final doc = PaywallBlockDoc.parse(
        docWith([
          {'id': 't', 'type': 'text', 'text': 'x'},
        ]),
      )!;
      expect(revnixBlockColor('@accent', doc), const Color(0xFF6478FF));
      expect(revnixBlockColor('@text', doc), const Color(0xFFF5F7FA));
      expect(revnixBlockColor('#ff0000', doc), const Color(0xFFFF0000));
      // A gradient has no single colour; the caller keeps its own default.
      expect(revnixBlockColor('linear-gradient(180deg,#000,#fff)', doc), isNull);
      expect(revnixBlockColor('@nonsense', doc), isNull);
      expect(revnixBlockColor(null, doc), isNull);
    });

    test('css rgba hex is reordered to flutter argb', () {
      final doc = PaywallBlockDoc.parse(
        docWith([
          {'id': 't', 'type': 'text', 'text': 'x'},
        ]),
      )!;
      // #RRGGBBAA in CSS, 0xAARRGGBB in Flutter — getting this backwards
      // paints the alpha as red.
      expect(revnixBlockColor('#ff000080', doc), const Color(0x80FF0000));
    });
  });

  group('rendering', () {
    testWidgets('a flow document renders its blocks in order', (tester) async {
      final doc = PaywallBlockDoc.parse(
        docWith([
          {'id': 't', 'type': 'text', 'text': 'Go Pro'},
          {'id': 'b', 'type': 'button', 'label': 'Continue'},
        ]),
      );
      await tester.pumpWidget(host(doc!));
      expect(find.text('Go Pro'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
    });

    testWidgets('a canvas document lays out at the design size', (tester) async {
      final doc = PaywallBlockDoc.parse(
        docWith([
          {'id': 't', 'type': 'text', 'text': 'Designed'},
        ], {'layout': 'canvas'}),
      );
      await tester.pumpWidget(host(doc!));
      expect(find.text('Designed'), findsOneWidget);
      final box = tester.widget<SizedBox>(
        find.descendant(of: find.byType(Transform), matching: find.byType(SizedBox)).first,
      );
      expect(box.width, kRevnixCanvasWidth);
      expect(box.height, kRevnixCanvasHeight);
    });

    testWidgets('the purchase button reports the selected package', (tester) async {
      String? bought;
      final doc = PaywallBlockDoc.parse(
        docWith([
          {'id': 'b', 'type': 'button', 'label': 'Go'},
        ]),
      );
      await tester.pumpWidget(host(doc!, onPurchase: (id) => bought = id));
      await tester.tap(find.text('Go'));
      expect(bought, 'annual');
    });

    testWidgets('a links block calls the host handler', (tester) async {
      var restored = 0;
      final doc = PaywallBlockDoc.parse(
        docWith([
          {'id': 'k', 'type': 'links'},
        ]),
      );
      await tester.pumpWidget(host(doc!, onRestore: () => restored += 1));
      await tester.tap(find.text('Restore'));
      expect(restored, 1);
    });

    testWidgets('a links block with everything switched off renders nothing', (tester) async {
      final doc = PaywallBlockDoc.parse(
        docWith([
          {
            'id': 'k',
            'type': 'links',
            'showRestore': false,
            'showTerms': false,
            'showPrivacy': false,
          },
        ]),
      );
      await tester.pumpWidget(host(doc!));
      expect(find.text('Restore'), findsNothing);
      expect(find.text('Terms'), findsNothing);
    });

    testWidgets('a products block renders one card per package', (tester) async {
      final doc = PaywallBlockDoc.parse(
        docWith([
          {'id': 'p', 'type': 'products'},
        ]),
      );
      await tester.pumpWidget(host(doc!));
      expect(find.text('Annual'), findsOneWidget);
      expect(find.text('Monthly'), findsOneWidget);
      expect(find.text(r'$59.99'), findsOneWidget);
    });

    testWidgets('a products card reports the tapped package', (tester) async {
      String? selected;
      final doc = PaywallBlockDoc.parse(
        docWith([
          {'id': 'p', 'type': 'products'},
        ]),
      );
      await tester.pumpWidget(host(doc!, onSelect: (id) => selected = id));
      await tester.tap(find.text('Monthly'));
      expect(selected, 'monthly');
    });

    testWidgets('a repeat card reports the tapped instance', (tester) async {
      String? selected;
      final doc = PaywallBlockDoc.parse(
        docWith([
          {
            'id': 'c',
            'type': 'card',
            'repeat': 'packages',
            'children': [
              {'id': 't', 'type': 'text', 'text': '{title}'},
            ],
          },
        ]),
      );
      await tester.pumpWidget(host(doc!, onSelect: (id) => selected = id));
      await tester.tap(find.text('Monthly'));
      expect(selected, 'monthly');
    });

    testWidgets('a packageIndex-pinned card reports its own package', (tester) async {
      String? selected;
      final doc = PaywallBlockDoc.parse(
        docWith([
          {
            'id': 'c',
            'type': 'card',
            'packageIndex': 1,
            'children': [
              {'id': 't', 'type': 'text', 'text': '{title}'},
            ],
          },
        ]),
      );
      await tester.pumpWidget(host(doc!, onSelect: (id) => selected = id));
      await tester.tap(find.text('Monthly'));
      expect(selected, 'monthly');
    });

    testWidgets('a card naming no package is decoration and stays inert', (tester) async {
      var selections = 0;
      final doc = PaywallBlockDoc.parse(
        docWith([
          {
            'id': 'c',
            'type': 'card',
            'children': [
              {'id': 't', 'type': 'text', 'text': 'Decoration'},
            ],
          },
        ]),
      );
      await tester.pumpWidget(host(doc!, onSelect: (_) => selections += 1));
      await tester.tap(find.text('Decoration'));
      expect(selections, 0);
    });

    testWidgets('the selected products card carries the highlight treatment', (tester) async {
      final doc = PaywallBlockDoc.parse(
        docWith([
          {'id': 'p', 'type': 'products', 'highlightSub': 'Best value'},
        ]),
      );
      // The highlight follows the selection, so it lands on the selected card
      // rather than being pinned to the first package.
      await tester.pumpWidget(host(doc!, selectedPackageId: 'monthly'));
      expect(find.text('Best value'), findsOneWidget);
      final card = find.ancestor(of: find.text('Best value'), matching: find.byType(Column)).first;
      expect(find.descendant(of: card, matching: find.text('Monthly')), findsOneWidget);
      expect(find.descendant(of: card, matching: find.text('Annual')), findsNothing);
    });

    testWidgets('a repeat card applies selectedStyle to the selected instance', (tester) async {
      final doc = PaywallBlockDoc.parse(
        docWith([
          {
            'id': 'c',
            'type': 'card',
            'repeat': 'packages',
            'style': {'radius': 4},
            'selectedStyle': {'radius': 20},
            'children': [
              {'id': 't', 'type': 'text', 'text': '{title}'},
            ],
          },
        ]),
      );
      await tester.pumpWidget(host(doc!, selectedPackageId: 'monthly'));
      double radiusOf(String title) {
        final box = tester
            .widgetList<Container>(
              find.ancestor(of: find.text(title), matching: find.byType(Container)),
            )
            .map((c) => c.decoration)
            .whereType<BoxDecoration>()
            .map((d) => d.borderRadius)
            .whereType<BorderRadius>()
            .first;
        return box.topLeft.x;
      }

      // selectedStyle merges over the base style on the selected instance
      // only — the other keeps the base radius.
      expect(radiusOf('Monthly'), 20.0);
      expect(radiusOf('Annual'), 4.0);
    });

    testWidgets('a pinned card takes selectedStyle when it is the selected one', (tester) async {
      Map<String, Object?> pinned(int index) => {
            'id': 'c$index',
            'type': 'card',
            'packageIndex': index,
            'style': {'radius': 4},
            'selectedStyle': {'radius': 20},
            'children': [
              {'id': 't$index', 'type': 'text', 'text': '{title}'},
            ],
          };
      final doc = PaywallBlockDoc.parse(docWith([pinned(0), pinned(1)]));
      await tester.pumpWidget(host(doc!, selectedPackageId: 'monthly'));
      double radiusOf(String title) => tester
          .widgetList<Container>(
            find.ancestor(of: find.text(title), matching: find.byType(Container)),
          )
          .map((c) => c.decoration)
          .whereType<BoxDecoration>()
          .map((d) => d.borderRadius)
          .whereType<BorderRadius>()
          .first
          .topLeft
          .x;
      // Tapping a pinned card changes what the CTA buys, so it has to show it.
      expect(radiusOf('Monthly'), 20.0);
      expect(radiusOf('Annual'), 4.0);
    });

    testWidgets('a list block renders its items with icons', (tester) async {
      final doc = PaywallBlockDoc.parse(
        docWith([
          {
            'id': 'l',
            'type': 'list',
            'items': [
              {'title': 'Offline downloads', 'description': 'Take it with you'},
              {'icon': '★', 'title': 'Priority support'},
            ],
          },
        ]),
      );
      await tester.pumpWidget(host(doc!));
      expect(find.text('Offline downloads'), findsOneWidget);
      expect(find.text('Take it with you'), findsOneWidget);
      expect(find.text('★'), findsOneWidget);
      expect(find.text('✓'), findsOneWidget);
    });

    testWidgets('a deeply nested tree renders to full depth', (tester) async {
      final doc = PaywallBlockDoc.parse(
        docWith([
          {
            'id': 'a',
            'type': 'card',
            'children': [
              {
                'id': 'b',
                'type': 'card',
                'layout': 'row',
                'children': [
                  {
                    'id': 'c',
                    'type': 'card',
                    'layout': 'stack',
                    'children': [
                      {'id': 'd', 'type': 'text', 'text': 'deep'},
                    ],
                  },
                ],
              },
            ],
          },
        ]),
      );
      await tester.pumpWidget(host(doc!));
      expect(find.text('deep'), findsOneWidget);
    });
  });

  // REV-252: the close affordance. A design MAY mark an element
  // `action: "close"`; the renderer supplies a close of its own ONLY when the
  // design marks none. That rule is what makes every paywall published before
  // close existed dismissible without being re-authored, while a design that
  // authors its own × never shows two.
  group('close affordance', () {
    const text = {'id': 'b1', 'type': 'text', 'text': 'Go Pro'};
    // The chip the renderer supplies itself, identified by its glyph. The
    // authored closes below all use a plain 'X', so this counts only the
    // renderer's own and the suppression assertions stay unambiguous.
    final fallback = find.text('\u00d7');

    testWidgets('a design authoring no close gets one from the renderer', (tester) async {
      final doc = PaywallBlockDoc.parse(docWith([text]));
      await tester.pumpWidget(host(doc!, onClose: () {}));
      expect(fallback, findsOneWidget);
    });

    testWidgets('no onClose means no close is drawn at all', (tester) async {
      // A dead close button is worse than none: the host performs dismissal,
      // so with no handler there is nothing the chip could do.
      final doc = PaywallBlockDoc.parse(docWith([text]));
      await tester.pumpWidget(host(doc!));
      expect(fallback, findsNothing);
    });

    testWidgets('a design authoring its own close gets no second one', (tester) async {
      final doc = PaywallBlockDoc.parse(docWith([
        text,
        {'id': 'x', 'type': 'text', 'text': 'X', 'action': 'close'},
      ]));
      await tester.pumpWidget(host(doc!, onClose: () {}));
      expect(fallback, findsNothing);
      expect(find.text('X'), findsOneWidget);
    });

    testWidgets('an authored close nested in a card still suppresses the fallback', (tester) async {
      final doc = PaywallBlockDoc.parse(docWith([
        {
          'id': 'c',
          'type': 'card',
          'children': [
            {'id': 'x', 'type': 'text', 'text': 'X', 'action': 'close'},
          ],
        },
      ]));
      await tester.pumpWidget(host(doc!, onClose: () {}));
      expect(fallback, findsNothing);
    });

    testWidgets('the renderer-supplied chip dismisses when tapped', (tester) async {
      var closed = 0;
      final doc = PaywallBlockDoc.parse(docWith([text]));
      await tester.pumpWidget(host(doc!, onClose: () => closed += 1));
      await tester.tap(fallback);
      expect(closed, 1);
    });

    testWidgets('an authored close element dismisses when tapped', (tester) async {
      var closed = 0;
      final doc = PaywallBlockDoc.parse(docWith([
        {'id': 'x', 'type': 'text', 'text': 'X', 'action': 'close'},
      ]));
      await tester.pumpWidget(host(doc!, onClose: () => closed += 1));
      await tester.tap(find.text('X'));
      expect(closed, 1);
    });

    testWidgets('a button marked close dismisses instead of purchasing', (tester) async {
      var closed = 0;
      final purchased = <String>[];
      final doc = PaywallBlockDoc.parse(docWith([
        {'id': 'b', 'type': 'button', 'label': 'Not now', 'action': 'close'},
      ]));
      await tester.pumpWidget(host(
        doc!,
        onClose: () => closed += 1,
        onPurchase: purchased.add,
      ));
      await tester.tap(find.text('Not now'));
      expect(closed, 1);
      expect(purchased, isEmpty, reason: 'a dismiss must never charge');
    });

    testWidgets('a close in a conditional card does not suppress the fallback', (tester) async {
      // A `repeat` card renders once per package (none, on an empty offering)
      // and a `packageIndex` card is hidden when the offering does not reach
      // that index — so a close inside one MIGHT not render. Suppressing on it
      // would leave the customer with no way out, the exact bug this fixes.
      const close = {'id': 'x', 'type': 'text', 'text': 'X', 'action': 'close'};
      for (final card in [
        {'id': 'c', 'type': 'card', 'repeat': 'packages', 'children': [close]},
        {'id': 'c', 'type': 'card', 'packageIndex': 5, 'children': [close]},
      ]) {
        final doc = PaywallBlockDoc.parse(docWith([card]));
        await tester.pumpWidget(host(doc!, onClose: () {}));
        expect(fallback, findsOneWidget);
      }
      // A plain card is unconditional, so its close DOES suppress.
      final plain = PaywallBlockDoc.parse(docWith([
        {'id': 'c', 'type': 'card', 'children': [close]},
      ]));
      await tester.pumpWidget(host(plain!, onClose: () {}));
      expect(fallback, findsNothing);
    });

    testWidgets('a close inside a carousel does not suppress the fallback', (tester) async {
      final doc = PaywallBlockDoc.parse(docWith([
        {
          'id': 'c',
          'type': 'card',
          'layout': 'carousel',
          'children': [
            {'id': 'p1', 'type': 'text', 'text': 'Page one'},
            {'id': 'x', 'type': 'text', 'text': 'X', 'action': 'close'},
          ],
        },
      ]));
      expect(revnixHasCloseAction(doc!.blocks), isFalse);
      await tester.pumpWidget(host(doc, onClose: () {}));
      expect(fallback, findsOneWidget);
    });

    testWidgets('an unknown action value leaves the element decorative', (tester) async {
      // Forward compatibility both ways: an action this SDK does not know must
      // not be mistaken for a close, nor suppress the fallback.
      final doc = PaywallBlockDoc.parse(docWith([
        {'id': 't', 'type': 'text', 'text': 'Go Pro', 'action': 'purchase'},
      ]));
      await tester.pumpWidget(host(doc!, onClose: () {}));
      expect(fallback, findsOneWidget);
    });
  });

  group('timer, video, toggle and carousel', () {
    test('parse into their own types and an unknown type is still skipped', () {
      final doc = PaywallBlockDoc.parse(
        docWith([
          {'id': 't1', 'type': 'timer', 'duration': 600, 'format': '{mm}:{ss}', 'expiredText': 'Gone'},
          {'id': 'v1', 'type': 'video', 'url': 'https://x/a.mp4', 'poster': 'https://x/a.jpg', 'fit': 'contain'},
          {'id': 'g1', 'type': 'toggle', 'label': 'Free trial', 'onPackageIndex': 0, 'offPackageIndex': 1},
          {'id': 'c1', 'type': 'card', 'layout': 'carousel', 'autoAdvance': 4, 'children': <Object?>[]},
          {'id': 'x', 'type': 'hologram'},
        ]),
      )!;
      final timer = doc.blocks[0] as TimerBlock;
      expect(timer.duration, 600);
      expect(timer.format, '{mm}:{ss}');
      expect(timer.expiredText, 'Gone');
      final video = doc.blocks[1] as VideoBlock;
      expect(video.poster, 'https://x/a.jpg');
      expect(video.fit, 'contain');
      final toggle = doc.blocks[2] as ToggleBlock;
      expect(toggle.label, 'Free trial');
      expect(toggle.offPackageIndex, 1);
      final card = doc.blocks[3] as CardBlock;
      expect(card.layout, 'carousel');
      expect(card.autoAdvance, 4);
      expect(doc.blocks[4], isA<UnknownBlock>());
    });

    test('countdown formatting matches the contract examples', () {
      expect(revnixFormatCountdown('{hh}:{mm}:{ss}', 3725), '01:02:05');
      expect(revnixFormatCountdown('{d}d {hh}:{mm}:{ss}', 90061), '1d 01:01:01');
      expect(revnixFormatCountdown('{hh}:{mm}', 90061), '25:01');
      expect(revnixFormatCountdown('{mm}:{ss} {mm}', 61), '01:01 01');
      expect(revnixFormatCountdown('{mm}:{ss}', 5400), '90:00');
      expect(revnixFormatCountdown('{mm}:{ss}', 7200), '120:00');
      expect(revnixFormatCountdown('{ss}s', 125), '125s');
    });

    test('remaining counts a duration from first display and expires a bad endsAt', () {
      final shown = DateTime.utc(2026, 1, 1);
      const timer = TimerBlock(id: 't', duration: 600);
      expect(revnixTimerRemaining(timer, shown, shown.add(const Duration(seconds: 90))), 510);
      expect(revnixTimerRemaining(timer, shown, shown.add(const Duration(hours: 1))), 0);
      const fixed = TimerBlock(id: 't', endsAt: '2026-01-01T00:01:00Z');
      expect(revnixTimerRemaining(fixed, shown, shown), 60);
      const broken = TimerBlock(id: 't', endsAt: 'soon');
      expect(revnixTimerRemaining(broken, shown, shown), 0);
    });

    test('toggle is ON on its trial package and a tap selects the other index', () {
      const toggle = ToggleBlock(id: 'g', label: 'Trial', onPackageIndex: 0, offPackageIndex: 1);
      final onState = revnixToggleState(toggle, packages, annual)!;
      expect(onState.on, isTrue);
      expect(onState.target, 'monthly');
      final offState = revnixToggleState(toggle, packages, monthly)!;
      expect(offState.on, isFalse);
      expect(offState.target, 'annual');
      const unreachable = ToggleBlock(id: 'g', label: 'Trial', onPackageIndex: 0, offPackageIndex: 5);
      expect(revnixToggleState(unreachable, packages, annual), isNull);
    });

    testWidgets('a toggle flips the selected package through the plan-card path', (tester) async {
      String? selected;
      final doc = PaywallBlockDoc.parse(
        docWith([
          {'id': 'g', 'type': 'toggle', 'label': 'Trial {price}', 'onPackageIndex': 0, 'offPackageIndex': 1},
        ]),
      );
      await tester.pumpWidget(host(doc!, onSelect: (id) => selected = id));
      expect(find.text(r'Trial $59.99'), findsOneWidget);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
      await tester.tap(find.byType(Switch));
      expect(selected, 'monthly');
      await tester.pumpWidget(host(doc, onSelect: (id) => selected = id, selectedPackageId: 'monthly'));
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
      await tester.tap(find.text(r'Trial $9.99'));
      expect(selected, 'annual');
    });

    testWidgets('a toggle naming an index the offering lacks is not drawn', (tester) async {
      final doc = PaywallBlockDoc.parse(
        docWith([
          {'id': 'g', 'type': 'toggle', 'label': 'Trial', 'onPackageIndex': 0, 'offPackageIndex': 9},
        ]),
      );
      await tester.pumpWidget(host(doc!));
      expect(find.byType(Switch), findsNothing);
    });

    testWidgets('a carousel pages its children, draws dots and auto-advances', (tester) async {
      final doc = PaywallBlockDoc.parse(
        docWith([
          {
            'id': 'c',
            'type': 'card',
            'layout': 'carousel',
            'autoAdvance': 2,
            'children': [
              {'id': 'p1', 'type': 'text', 'text': 'Page one'},
              {'id': 'p2', 'type': 'text', 'text': 'Page two'},
            ],
          },
        ]),
      );
      await tester.pumpWidget(host(doc!));
      expect(find.byType(PageView), findsOneWidget);
      expect(tester.getSize(find.byType(PageView)).height, 220);
      expect(find.text('Page one'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Page two'), findsOneWidget);
      expect(find.text('Page one'), findsNothing);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Page one'), findsOneWidget);
    });

    testWidgets('a timer draws like text, then its expired text or nothing at zero', (tester) async {
      final doc = PaywallBlockDoc.parse(
        docWith([
          {'id': 'a', 'type': 'timer', 'duration': 7230, 'format': 'Ends in {hh}:{mm}'},
          {'id': 'b', 'type': 'timer', 'endsAt': '2000-01-01T00:00:00Z', 'expiredText': 'Expired'},
          {'id': 'c', 'type': 'timer', 'endsAt': '2000-01-01T00:00:00Z', 'format': 'hidden {ss}'},
        ]),
      );
      await tester.pumpWidget(host(doc!));
      expect(find.text('Ends in 02:00'), findsOneWidget);
      expect(find.text('Expired'), findsOneWidget);
      expect(find.textContaining('hidden'), findsNothing);
    });

    testWidgets('a video draws as its poster box and says so', (tester) async {
      final messages = <String>[];
      final doc = PaywallBlockDoc.parse(
        docWith([
          {'id': 'v', 'type': 'video', 'url': 'https://x/a.mp4'},
        ]),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RevnixPaywallBlockScreen(
              ctx: BlockRenderContext(
                doc: doc!,
                packages: packages,
                onPurchase: (_) {},
                onSelect: (_) {},
                onDiagnostic: messages.add,
              ),
            ),
          ),
        ),
      );
      expect(messages, contains('video drawn as its poster: no built-in player'));
      expect(find.byType(Image), findsNothing);
    });
  });

  group('onboarding screens', () {
    final onboarding = docWith(
      [
        {'id': 'p_t', 'type': 'text', 'text': 'Go Pro'},
        {'id': 'p_b', 'type': 'button', 'label': 'Start free trial'},
      ],
      {
        'screens': [
          [
            {'id': 's1_t', 'type': 'text', 'text': 'Welcome'},
            {'id': 's1_n', 'type': 'button', 'label': 'Continue', 'action': 'next'},
            {'id': 's1_x', 'type': 'text', 'text': 'X', 'action': 'close'},
          ],
          [
            {'id': 's2_t', 'type': 'text', 'text': 'Track every workout'},
            {'id': 's2_b', 'type': 'text', 'text': 'Back', 'action': 'back'},
            {'id': 's2_n', 'type': 'button', 'label': 'Next', 'action': 'next'},
          ],
        ],
        'locales': {
          'es': {'s1_t.text': 'Bienvenido', 's1_n.label': 'Continuar'},
        },
      },
    );
    final dots = find.byWidgetPredicate((w) =>
        w is Container &&
        w.constraints?.maxWidth == 6 &&
        (w.decoration as BoxDecoration?)?.shape == BoxShape.circle);

    Widget paywall({
      String? locale,
      void Function(String)? onPurchase,
      VoidCallback? onClose,
    }) =>
        MaterialApp(
          home: RevnixPaywall(
            config: PaywallConfig(
              template: 'classic',
              headline: 'Go Pro',
              ctaLabel: 'Continue',
              blocks: onboarding,
            ),
            packages: packages,
            disableViewTracking: true,
            locale: locale,
            onPurchase: onPurchase ?? (_) {},
            onClose: onClose,
          ),
        );

    test('parses screens and the next/back actions, dropping malformed screens', () {
      final doc = PaywallBlockDoc.parse({
        ...onboarding,
        'screens': [
          ...onboarding['screens']! as List,
          'not a screen',
          <Object?>[],
          [
            {'id': 'u', 'type': 'hologram'},
          ],
        ],
      })!;
      expect(doc.screens, hasLength(3));
      expect((doc.screens[0][1] as ButtonBlock).action, BlockAction.next);
      expect((doc.screens[1][1] as TextBlock).action, BlockAction.back);
      expect(doc.screens[2].single, isA<UnknownBlock>());
      expect(PaywallBlockDoc.parse(docWith([{'id': 't', 'type': 'text', 'text': 'a'}]))!.screens, isEmpty);
    });

    testWidgets('next and back navigate, never buy, and dots show only on intro screens', (tester) async {
      final purchased = <String>[];
      await tester.pumpWidget(paywall(onPurchase: purchased.add));
      expect(find.text('Welcome'), findsOneWidget);
      expect(dots, findsNWidgets(3));

      await tester.tap(find.text('Continue'));
      await tester.pump();
      expect(find.text('Track every workout'), findsOneWidget);
      expect(dots, findsNWidgets(3));

      await tester.tap(find.text('Back'));
      await tester.pump();
      expect(find.text('Welcome'), findsOneWidget);

      await tester.tap(find.text('Continue'));
      await tester.pump();
      await tester.tap(find.text('Next'));
      await tester.pump();
      expect(find.text('Go Pro'), findsOneWidget);
      expect(dots, findsNothing);
      expect(purchased, isEmpty);

      await tester.tap(find.text('Start free trial'));
      expect(purchased, ['annual']);
    });

    int? step(int index, BlockAction action, Object? goto, [List<int> history = const []]) =>
        revnixStepScreen(3, index, action, goto, history);

    Object? gotoOf(String type, Object? raw) {
      final extra = switch (type) {
        'button' => {'label': 'Go'},
        'text' => {'text': 'Go'},
        _ => <String, Object?>{},
      };
      final doc = PaywallBlockDoc.parse(docWith([
        {'id': 'b', 'type': type, ...extra, 'action': 'next', 'goto': raw},
      ]))!;
      return switch (doc.blocks.single) {
        ButtonBlock b => b.goto,
        TextBlock t => t.goto,
        ImageBlock i => i.goto,
        _ => fail('unexpected block'),
      };
    }

    test('next follows a valid goto forward, backward and to the paywall', () {
      expect(step(0, BlockAction.next, 1), 1);
      expect(step(0, BlockAction.next, 2), 2);
      expect(step(1, BlockAction.next, 0), 0);
      expect(step(2, BlockAction.next, 0), 0);
      expect(step(0, BlockAction.next, 'paywall'), 3);
      expect(step(0, BlockAction.next, null), 1);
    });

    test('next with an invalid goto falls back to the next screen', () {
      for (final bad in [-1, 3, 99, 0.5, '1', 'intro', true, null, <String, Object?>{}]) {
        expect(step(0, BlockAction.next, bad), 1, reason: '$bad');
      }
    });

    test('back returns the last history entry, else the previous screen', () {
      expect(step(1, BlockAction.back, null, [2]), 2);
      expect(step(2, BlockAction.back, null, [0, 1]), 1);
      expect(step(1, BlockAction.back, null), 0);
      expect(step(0, BlockAction.back, null), isNull);
    });

    test('a tap past the last intro screen does nothing', () {
      expect(step(3, BlockAction.next, 0), isNull);
      expect(step(3, BlockAction.next, null), isNull);
      expect(step(3, BlockAction.back, null, [1]), isNull);
    });

    test('goto parses on button, text and image blocks', () {
      for (final type in ['button', 'text', 'image']) {
        expect(gotoOf(type, 'paywall'), 'paywall', reason: type);
        expect(gotoOf(type, 2), 2, reason: type);
        expect(gotoOf(type, 0), 0, reason: type);
      }
    });

    test('a goto that is not an integer or paywall parses as absent', () {
      for (final type in ['button', 'text', 'image']) {
        for (final raw in [-1, 0.5, '1', 'intro', true, null, <String, Object?>{}]) {
          expect(gotoOf(type, raw), isNull, reason: '$type $raw');
        }
      }
    });

    test('localizing a doc keeps the goto on intro screen blocks', () {
      final doc = PaywallBlockDoc.parse(docWith(
        [
          {'id': 'p_t', 'type': 'text', 'text': 'Go Pro'},
        ],
        {
          'screens': [
            [
              {'id': 's1_n', 'type': 'button', 'label': 'Skip', 'action': 'next', 'goto': 'paywall'},
              {'id': 's1_t', 'type': 'text', 'text': 'Jump', 'action': 'next', 'goto': 2},
            ],
            <Object?>[],
          ],
          'locales': {
            'es': {'s1_n.label': 'Saltar', 's1_t.text': 'Saltar ya'},
          },
        },
      ))!;
      final localized = revnixLocalizeDoc(doc, 'es');
      final button = localized.screens[0][0] as ButtonBlock;
      final text = localized.screens[0][1] as TextBlock;
      expect(button.label, 'Saltar');
      expect(button.goto, 'paywall');
      expect(text.text, 'Saltar ya');
      expect(text.goto, 2);
    });

    testWidgets('next and back on the paywall itself are inert', (tester) async {
      final purchased = <String>[];
      final doc = PaywallBlockDoc.parse(docWith([
        {'id': 'n', 'type': 'button', 'label': 'Onward', 'action': 'next'},
        {'id': 'b', 'type': 'text', 'text': 'Back', 'action': 'back'},
      ]));
      await tester.pumpWidget(host(doc!, onPurchase: purchased.add));
      await tester.tap(find.text('Onward'));
      await tester.tap(find.text('Back'));
      expect(purchased, isEmpty);
      expect(find.text('Onward'), findsOneWidget);
    });

    testWidgets('the locale overlay reaches intro screen blocks', (tester) async {
      final localized = revnixLocalizeDoc(PaywallBlockDoc.parse(onboarding)!, 'es');
      expect((localized.screens[0][0] as TextBlock).text, 'Bienvenido');
      await tester.pumpWidget(paywall(locale: 'es'));
      expect(find.text('Bienvenido'), findsOneWidget);
      expect(find.text('Continuar'), findsOneWidget);
    });

    testWidgets('a host without onScreen opens on the paywall, with no dots', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RevnixPaywallBlockScreen(
              ctx: BlockRenderContext(
                doc: PaywallBlockDoc.parse(onboarding)!,
                packages: packages,
                onPurchase: (_) {},
                onSelect: (_) {},
              ),
            ),
          ),
        ),
      );
      expect(find.text('Go Pro'), findsOneWidget);
      expect(find.text('Welcome'), findsNothing);
      expect(dots, findsNothing);
    });

    testWidgets('the fallback close follows the current screen', (tester) async {
      final doc = PaywallBlockDoc.parse(onboarding)!;
      expect(revnixHasCloseAction(doc.screens[0]), isTrue);
      expect(revnixHasCloseAction(doc.screens[1]), isFalse);
      var closed = 0;
      await tester.pumpWidget(paywall(onClose: () => closed += 1));
      expect(find.text('\u00d7'), findsNothing);
      await tester.tap(find.text('X'));
      expect(closed, 1);
      await tester.tap(find.text('Continue'));
      await tester.pump();
      expect(find.text('\u00d7'), findsOneWidget);
    });
  });
}
