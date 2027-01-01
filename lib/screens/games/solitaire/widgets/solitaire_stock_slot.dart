import 'package:material_ui/material_ui.dart';
import 'package:quibspace/screens/games/solitaire/widgets/solitaire_card_back.dart';
import 'package:quibspace/screens/games/solitaire/widgets/solitaire_empty_slot.dart';

class SolitaireStockSlot extends StatelessWidget {
  const SolitaireStockSlot({
    super.key,
    required this.hasCards,
    required this.canRecycle,
    required this.isDark,
    required this.onTap,
  });

  final bool hasCards;
  final bool canRecycle;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 160),
            transitionBuilder: (child, anim) =>
                FadeTransition(opacity: anim, child: child),
            child: hasCards
                ? SolitaireCardBack(
                    width: constraints.maxWidth,
                    height: constraints.maxHeight,
                    isDark: isDark,
                  )
                : SolitaireEmptySlot(
                    key: const ValueKey('stock_empty'),
                    isDark: isDark,
                    label: canRecycle ? '↻' : '',
                  ),
          );
        },
      ),
    );
  }
}
