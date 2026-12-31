import 'package:flutter/foundation.dart';
import 'package:wger/features/rpgenda/hero/hero_art.dart';

/// The hero the user plays as: a class and the colours they chose for its outfit, skin
/// and hair. It is part of the account, so it follows the user to every device.
@immutable
class RpgHeroLook {
  /// The original character, as it was drawn.
  const RpgHeroLook({this.kind = 'ladino', this.color = 0, this.skin = 6, this.hair = 5});

  /// A class as it comes, before the user changes any colour.
  RpgHeroLook.of(RpgHeroKind kind)
    : this(kind: kind.id, color: kind.color, skin: kind.skin, hair: kind.hair);

  /// Reads what [toJson] wrote. Anything this version does not know or does not find (a
  /// class from a newer app, an index past the end of a list, a hero saved before skins
  /// could be chosen) falls back to what the class starts with instead of failing: a hero
  /// is never worth losing the rest of the account over.
  factory RpgHeroLook.fromJson(Object? json) {
    if (json is! Map) {
      return const RpgHeroLook();
    }
    int index(String key, int length, int fallback) {
      final value = json[key];
      return value is int && value >= 0 && value < length ? value : fallback;
    }

    final id = json['kind'];
    final kind = rpgHeroKinds.where((k) => k.id == id).firstOrNull ?? rpgHeroKinds.first;
    return RpgHeroLook(
      kind: kind.id,
      color: index('color', rpgHeroColors.length, kind.color),
      skin: index('skin', rpgHeroSkins.length, kind.skin),
      hair: index('hair', rpgHeroHairs.length, kind.hair),
    );
  }

  final String kind;

  /// Indexes into [rpgHeroColors], [rpgHeroSkins] and [rpgHeroHairs].
  final int color, skin, hair;

  RpgHeroKind get kindData =>
      rpgHeroKinds.where((k) => k.id == kind).firstOrNull ?? rpgHeroKinds.first;

  RpgHeroLook copyWith({int? color, int? skin, int? hair}) => RpgHeroLook(
    kind: kind,
    color: color ?? this.color,
    skin: skin ?? this.skin,
    hair: hair ?? this.hair,
  );

  Map<String, dynamic> toJson() => {'kind': kind, 'color': color, 'skin': skin, 'hair': hair};

  @override
  bool operator ==(Object other) =>
      other is RpgHeroLook &&
      other.kind == kind &&
      other.color == color &&
      other.skin == skin &&
      other.hair == hair;

  @override
  int get hashCode => Object.hash(kind, color, skin, hair);
}
