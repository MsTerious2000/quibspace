import 'package:cupertino_ui/cupertino_ui.dart';

enum SolitaireSuit { spades, hearts, clubs, diamonds }

extension SolitaireSuitX on SolitaireSuit {
  String get symbol => switch (this) {
    SolitaireSuit.spades => '♠',
    SolitaireSuit.hearts => '♥',
    SolitaireSuit.clubs => '♣',
    SolitaireSuit.diamonds => '♦',
  };

  IconData get icon => switch (this) {
    SolitaireSuit.spades => CupertinoIcons.suit_spade_fill,
    SolitaireSuit.hearts => CupertinoIcons.suit_heart_fill,
    SolitaireSuit.clubs => CupertinoIcons.suit_club_fill,
    SolitaireSuit.diamonds => CupertinoIcons.suit_diamond_fill,
  };

  bool get isRed =>
      this == SolitaireSuit.hearts || this == SolitaireSuit.diamonds;
}
