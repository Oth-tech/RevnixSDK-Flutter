import 'dart:async';

import 'package:flutter/material.dart';

import '../errors.dart';
import '../models.dart';
import '../revnix_client.dart';
import 'revnix_paywall.dart';

enum _Step { main, reasons, offer, saved }

/// The customer's subscription screen: active entitlements, restore, and the
/// cancel flow (reasons, an optional save offer, then the store's manage
/// subscriptions page).
///
/// [packages] builds the offer's rows from the store, the same rows you pass
/// to [RevnixPaywall]. [onRestore] replaces the built-in [RevnixClient.restore]
/// and returns how many purchases were restored. [onClose] dismisses the
/// screen; the host performs it.
class RevnixCustomerCenter extends StatefulWidget {
  const RevnixCustomerCenter({
    super.key,
    required this.client,
    required this.onClose,
    required this.packages,
    this.onRestore,
    this.theme,
    this.locale,
  });

  final RevnixClient client;
  final VoidCallback onClose;
  final Future<List<RevnixPaywallPackage>> Function(
    PlacementResolution resolution,
  ) packages;
  final Future<int> Function()? onRestore;
  final RevnixPaywallTheme? theme;
  final String? locale;

  @override
  State<RevnixCustomerCenter> createState() => _RevnixCustomerCenterState();
}

class _RevnixCustomerCenterState extends State<RevnixCustomerCenter> {
  _Step _step = _Step.main;
  List<Entitlement>? _active;
  int _cursor = 0;
  bool _failed = false;
  String? _notice;
  Timer? _noticeTimer;
  bool _busy = false;
  bool _left = false;
  bool _picked = false;
  bool _starting = false;
  bool _purchasing = false;
  List<CancelReason> _reasons = const [];
  CancelReason? _reason;
  PlacementResolution? _resolution;
  List<RevnixPaywallPackage> _offerPackages = const [];

  RevnixClient get _client => widget.client;

  @override
  void initState() {
    super.initState();
    _showRead(_client.entitlements());
  }

  @override
  void dispose() {
    _noticeTimer?.cancel();
    super.dispose();
  }

  Future<void> _showRead(Future<CustomerEntitlements> read) async {
    try {
      final result = await read;
      if (!mounted) return;
      setState(() {
        _active = result.entitlements.where((e) => e.isActive).toList();
        _cursor = result.cursor;
        _failed = false;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _track(String event) =>
      unawaited(_client.track(event).then((_) {}, onError: (_) {}));

  void _showNotice(String text) {
    _noticeTimer?.cancel();
    setState(() => _notice = text);
    _noticeTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _notice = null);
    });
  }

  Future<void> _restore() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final restored = await (widget.onRestore ?? _client.restore)();
      if (!mounted) return;
      _showNotice(restored > 0 ? 'Purchases restored.' : 'Nothing to restore.');
      if (restored > 0) {
        await _showRead(_client.waitForEntitlements(_cursor + 1));
      }
    } catch (_) {
      if (mounted) _showNotice('Could not restore purchases.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _leave(CancelReason reason) async {
    if (_left || !mounted) return;
    _left = true;
    _track('cancel_left_${reason.id}');
    await _client.showManageSubscriptions();
    if (mounted) widget.onClose();
  }

  Future<void> _startCancel() async {
    if (_starting) return;
    _starting = true;
    _track('cancel_started');
    setState(() => _busy = true);
    final reasons = await _client.cancelReasons();
    if (!mounted) return;
    setState(() => _busy = false);
    if (reasons.isNotEmpty) {
      _starting = false;
      setState(() {
        _reasons = reasons;
        _step = _Step.reasons;
      });
      return;
    }
    await _client.showManageSubscriptions();
    if (mounted) widget.onClose();
  }

  Future<void> _pickReason(CancelReason reason) async {
    if (_picked) return;
    _picked = true;
    setState(() => _busy = true);
    _track('cancel_reason_${reason.id}');
    final key = reason.placementKey;
    if (key == null) {
      await _leave(reason);
      return;
    }
    PlacementResolution? resolution;
    var packages = const <RevnixPaywallPackage>[];
    var allowed = false;
    try {
      resolution = await _client.resolvePlacement(key);
      if (resolution.paywall != null) {
        packages = await widget.packages(resolution);
        allowed = packages.isNotEmpty &&
            await _client.canReplaceWith([
              for (final p in resolution.offering.packages) p.productId,
            ]);
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() => _busy = false);
    if (!allowed) {
      await _leave(reason);
      return;
    }
    setState(() {
      _reason = reason;
      _resolution = resolution;
      _offerPackages = packages;
      _step = _Step.offer;
    });
  }

  Future<void> _buy(String packageId) async {
    final reason = _reason!;
    final productId = _resolution!.offering.packages
        .where((p) => p.packageId == packageId)
        .firstOrNull
        ?.productId;
    if (_purchasing || productId == null) return;
    setState(() => _purchasing = true);
    try {
      final result = await _client.purchase(productId, replace: true);
      if (result != null) {
        _track('cancel_saved_${reason.id}');
        if (mounted) setState(() => _step = _Step.saved);
      }
    } catch (err) {
      if (err is RevnixException && err.code == 'replace_refused') {
        unawaited(_leave(reason));
      }
    } finally {
      _purchasing = false;
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_step == _Step.offer) {
      final resolution = _resolution!;
      final paywall = resolution.paywall!;
      return RevnixPaywall(
        config: paywall.config,
        packages: _offerPackages,
        onPurchase: _buy,
        loading: _purchasing,
        onClose: () {
          if (!_purchasing) _leave(_reason!);
        },
        client: _client,
        placementKey: resolution.placementKey,
        paywallId: paywall.paywallId,
        theme: widget.theme,
        locale: widget.locale,
      );
    }

    const base = RevnixPaywallTheme.dark;
    final background = widget.theme?.background ?? base.background!;
    final primary = widget.theme?.textPrimary ?? base.textPrimary!;
    final secondary = widget.theme?.textSecondary ?? base.textSecondary!;
    final border = widget.theme?.border ?? base.border!;
    final body = TextStyle(fontSize: 15, color: secondary);

    Widget button(String label, VoidCallback onPressed) => OutlinedButton(
          onPressed: _busy ? null : onPressed,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(44),
            side: BorderSide(color: border),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: primary,
            ),
          ),
        );

    Widget title(String text) => Semantics(
          header: true,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              text,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: primary,
              ),
            ),
          ),
        );

    final active = _active;
    final canCancel = !_failed &&
        active != null &&
        active.any((e) =>
            e.sources.any((s) => s.kind == 'subscription' && s.isActive));

    final children = switch (_step) {
      _Step.main => [
          title('Your subscription'),
          if (_failed)
            Text('Could not load your subscription. Try again later.',
                style: body)
          else if (active == null)
            Center(child: CircularProgressIndicator(color: secondary))
          else if (active.isEmpty)
            Text('You have no active subscription.', style: body)
          else
            for (final e in active)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.entitlementId,
                      style: TextStyle(fontSize: 15, color: primary)),
                  Text(
                    e.expiresAt == null
                        ? 'Active'
                        : 'Active until ${(Localizations.of<MaterialLocalizations>(context, MaterialLocalizations) ?? const DefaultMaterialLocalizations()).formatMediumDate(DateTime.fromMillisecondsSinceEpoch(e.expiresAt!))}',
                    style: body,
                  ),
                ],
              ),
          button('Restore purchases', _restore),
          if (canCancel) button('Cancel subscription', _startCancel),
          if (_notice != null)
            Semantics(liveRegion: true, child: Text(_notice!, style: body)),
        ],
      _Step.reasons => [
          title('Why do you want to cancel?'),
          for (final reason in _reasons)
            button(reason.label, () => _pickReason(reason)),
          button('Back', () => setState(() => _step = _Step.main)),
        ],
      _ => [
          title('Thanks for staying.'),
          button('Done', widget.onClose),
        ],
    };

    return Material(
      color: background,
      child: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                tooltip: 'Close',
                onPressed: widget.onClose,
                icon: Icon(Icons.close, color: primary),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: children,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
