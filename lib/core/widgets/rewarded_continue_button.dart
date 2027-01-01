import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/services/rewarded_ad_service.dart';

class RewardedContinueButton extends StatefulWidget {
  const RewardedContinueButton({
    super.key,
    required this.label,
    required this.onRewarded,
    required this.hasUsedAd,
    required this.onAdAttempted,
  });

  final String label;
  final VoidCallback onRewarded;
  final bool hasUsedAd;
  final VoidCallback onAdAttempted;

  @override
  State<RewardedContinueButton> createState() => _RewardedContinueButtonState();
}

class _RewardedContinueButtonState extends State<RewardedContinueButton> {
  final _rewardedAds = RewardedAdService.instance;
  bool _adAttempted = false;

  @override
  void initState() {
    super.initState();
    _rewardedAds.addListener(_onAdStateChanged);
    if (!widget.hasUsedAd) {
      _rewardedAds.loadIfNeeded();
    }
  }

  @override
  void dispose() {
    _rewardedAds.removeListener(_onAdStateChanged);
    super.dispose();
  }

  void _onAdStateChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _showAd() async {
    try {
      await _rewardedAds.show(
        onRewarded: () {
          if (mounted) widget.onRewarded();
        },
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('The ad could not be shown. Please try again.'),
          ),
        );
      }
    }
  }

  void _onPressed() {
    if (widget.hasUsedAd || _adAttempted) return;
    setState(() => _adAttempted = true);
    widget.onAdAttempted();
    _showAd();
  }

  @override
  Widget build(BuildContext context) {
    final isUsed = widget.hasUsedAd || _adAttempted;
    final isLoading = _rewardedAds.isLoading;
    final isReady = _rewardedAds.isReady;

    if (isUsed || (!isLoading && !isReady)) {
      return const SizedBox.shrink();
    }

    return OutlinedButton.icon(
      onPressed: isReady ? _onPressed : null,
      icon: isLoading
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.play_circle_outline_rounded),
      label: Text(isLoading ? 'Preparing ad…' : widget.label),
    );
  }
}
