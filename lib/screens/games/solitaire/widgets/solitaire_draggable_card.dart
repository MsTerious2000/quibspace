import 'package:material_ui/material_ui.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_playing_card.dart';
import 'package:quibspace/screens/games/solitaire/widgets/solitaire_card_face.dart';

class SolitaireDraggableCard extends StatelessWidget {
  const SolitaireDraggableCard({
    super.key,
    required this.card,
    required this.width,
    required this.height,
    required this.isDark,
    required this.isSelected,
    required this.dragCards,
    required this.onTap,
    this.onDragStarted,
  });

  final SolitairePlayingCard card;
  final double width;
  final double height;
  final bool isDark;
  final bool isSelected;
  final List<SolitairePlayingCard> dragCards;
  final VoidCallback onTap;
  final VoidCallback? onDragStarted;

  @override
  Widget build(BuildContext context) {
    final face = AnimatedScale(
      duration: const Duration(milliseconds: 130),
      curve: Curves.easeOutCubic,
      scale: isSelected ? 1.04 : 1.0,
      child: SolitaireCardFace(
        card: card,
        width: width,
        height: height,
        isDark: isDark,
        isSelected: isSelected,
      ),
    );

    return Draggable<List<SolitairePlayingCard>>(
      data: dragCards,
      onDragStarted: onDragStarted,
      feedback: Material(
        color: Colors.transparent,
        elevation: 8,
        borderRadius: BorderRadius.circular(5),
        child: Transform.scale(
          scale: 1.04,
          child: SizedBox(
            width: width,
            height: height + (dragCards.length - 1) * 20,
            child: Stack(
              children: [
                for (int i = 0; i < dragCards.length; i++)
                  Positioned(
                    top: i * 20.0,
                    left: 0,
                    child: SolitaireCardFace(
                      card: dragCards[i],
                      width: width,
                      height: height,
                      isDark: isDark,
                      isSelected: true,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      childWhenDragging: AnimatedOpacity(
        duration: const Duration(milliseconds: 120),
        opacity: 0.3,
        child: face,
      ),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: face,
      ),
    );
  }
}
