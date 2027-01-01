import 'dart:async';

import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/services/ad_config.dart';
import 'package:quibspace/core/services/ad_consent_service.dart';

enum AdBannerPlacement { top, bottom }

class AdBannerShell extends StatefulWidget {
  const AdBannerShell({
    super.key,
    required this.child,
    this.placement = AdBannerPlacement.top,
    this.useSafeArea = false,
  });

  final Widget child;
  final AdBannerPlacement placement;
  final bool useSafeArea;

  @override
  State<AdBannerShell> createState() => _AdBannerShellState();
}

class _AdBannerShellState extends State<AdBannerShell>
    with WidgetsBindingObserver {
  BannerAd? _banner;
  BannerAd? _pending;
  int? _requestedWidth;
  Timer? _requestTimer;
  AdSize? _adSize;
  double _reservedHeight = 0;
  bool _isForeground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AdConsentService.instance.addListener(_onConsentChanged);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isForeground = state == AppLifecycleState.resumed;
    if (!_isForeground) {
      _requestTimer?.cancel();
      _requestTimer = null;
    } else if (_banner == null && _pending == null) {
      final width = _requestedWidth;
      if (width != null) _loadAd(width);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!AdConfig.isBannerEnabled) return;

    final mq = MediaQuery.of(context);
    final safeWidth = (mq.size.width - mq.padding.left - mq.padding.right)
        .truncate();

    if (safeWidth > 0 && safeWidth != _requestedWidth) {
      _requestedWidth = safeWidth;
      _pending?.dispose();
      _pending = null;
      _loadAd(safeWidth);
    }
  }

  void _onConsentChanged() {
    final consent = AdConsentService.instance;
    if (!consent.canRequestAds) {
      _requestTimer?.cancel();
      _requestTimer = null;
      final oldBanner = _banner;
      _pending?.dispose();
      setState(() {
        _pending = null;
        _banner = null;
        _adSize = null;
        _reservedHeight = 0;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => oldBanner?.dispose());
      return;
    }

    final width = _requestedWidth;
    if (_banner == null && _pending == null && width != null) {
      _loadAd(width);
    }
  }

  Future<void> _loadAd(int width) async {
    if (!mounted ||
        !_isForeground ||
        _pending != null ||
        !AdConsentService.instance.canRequestAds) {
      return;
    }

    final adaptiveSize = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(
      width,
    );
    if (!mounted ||
        adaptiveSize == null ||
        width != _requestedWidth ||
        !_isForeground ||
        !AdConsentService.instance.canRequestAds) {
      return;
    }

    final consent = AdConsentService.instance;
    if (!consent.tryStartBannerRequest()) {
      _scheduleBannerRequest(width, consent.bannerRequestDelay);
      return;
    }

    final targetSize = adaptiveSize.height > 65 ? AdSize.banner : adaptiveSize;

    setState(() {
      _reservedHeight = targetSize.height.toDouble();
    });

    _pending?.dispose();

    _pending = BannerAd(
      adUnitId: AdConfig.bannerUnitId,
      size: targetSize,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) async {
          if (!mounted || ad != _pending) return;
          final bannerAd = ad as BannerAd;
          final platformSize = await bannerAd.getPlatformAdSize();
          if (!mounted || ad != _pending) return;

          final old = _banner;
          setState(() {
            _banner = bannerAd;
            _adSize = platformSize ?? targetSize;
            _reservedHeight = (_adSize!.height).toDouble();
            _pending = null;
          });
          WidgetsBinding.instance.addPostFrameCallback((_) => old?.dispose());
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('Banner failed to load: $error');
          if (!mounted || ad != _pending) return;
          ad.dispose();
          setState(() {
            _pending = null;
            if (_banner == null) _reservedHeight = 0;
          });
        },
      ),
    )..load();
  }

  void _scheduleBannerRequest(int width, Duration delay) {
    if (!_isForeground || delay <= Duration.zero) return;

    _requestTimer?.cancel();
    _requestTimer = Timer(delay, () {
      _requestTimer = null;
      if (mounted && _isForeground && width == _requestedWidth) {
        _loadAd(width);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    AdConsentService.instance.removeListener(_onConsentChanged);
    _requestTimer?.cancel();
    _pending?.dispose();
    _banner?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final banner = _banner;
    final adSize = _adSize;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final isTop = widget.placement == AdBannerPlacement.top;

    final reserveSlot =
        AdConfig.isBannerEnabled &&
        AdConsentService.instance.canRequestAds &&
        _reservedHeight > 0 &&
        !keyboardOpen;
    final showBanner = banner != null && adSize != null && reserveSlot;

    final adSlot = reserveSlot
        ? ColoredBox(
            color: Theme.of(context).colorScheme.surface,
            child: SafeArea(
              top: isTop && widget.useSafeArea,
              bottom: !isTop && widget.useSafeArea,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!isTop) const Divider(height: 1, thickness: 1),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: double.infinity,
                    height: _reservedHeight,
                    child: showBanner
                        ? Center(
                            child: SizedBox(
                              width: adSize.width.toDouble(),
                              height: adSize.height.toDouble(),
                              child: AdWidget(
                                key: ValueKey(banner),
                                ad: banner,
                              ),
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(height: 4),
                  if (isTop) const Divider(height: 1, thickness: 1),
                ],
              ),
            ),
          )
        : const SizedBox.shrink();

    final bodyContent = Expanded(
      child: MediaQuery.removePadding(
        context: context,
        removeTop: isTop && reserveSlot && widget.useSafeArea,
        removeBottom: !isTop && reserveSlot && widget.useSafeArea,
        child: widget.child,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: isTop ? [adSlot, bodyContent] : [bodyContent, adSlot],
    );
  }
}
