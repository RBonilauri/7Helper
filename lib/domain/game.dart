import 'package:helper7/domain/categories.dart';

T? _byName<T extends Enum>(List<T> values, Object? name) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return null;
}

class PlayerSheet {
  new({
    required this.name,
    this.wonder,
    Map<Category, int>? values,
    List<int>? symbols,
  }) : values = values ?? {},
       symbols = symbols ?? [0, 0, 0];

  factory fromJson(Map<String, dynamic> j) {
    final raw = (j['values'] as Map?) ?? const {};
    return PlayerSheet(
      name: j['name'] as String,
      wonder: _byName(Wonder.values, j['wonder']),
      values: {
        for (final e in raw.entries)
          if (_byName(Category.values, e.key) case final Category c)
            c: (e.value as num).toInt(),
      },
      symbols: [
        for (final n in (j['symbols'] as List?) ?? const [0, 0, 0])
          (n as num).toInt(),
      ],
    );
  }

  String name;
  Wonder? wonder;

  /// Ce que la personne saisit. Pour le trésor ce sont des pièces, pour les
  /// Grands Temples un nombre de cartes.
  final Map<Category, int> values;

  /// Compas, tablettes, rouages (7 Wonders uniquement).
  final List<int> symbols;

  int operator [](Category c) => values[c] ?? 0;

  Map<String, dynamic> toJson() => {
    'name': name,
    if (wonder != null) 'wonder': wonder!.name,
    'values': {for (final e in values.entries) e.key.name: e.value},
    'symbols': symbols,
  };
}

/// Une victoire qui termine un duel sans compter les points.
enum Supremacy {
  military('militaire'),
  science('scientifique'),
  politics('politique');

  new(this.label);
  final String label;
}

class Game {
  new({
    required this.id,
    required this.kind,
    required this.playedAt,
    required this.players,
    Set<Expansion>? expansions,
    this.conflict = 0,
    this.suddenWin,
    this.suddenWinner,
    this.note = '',
  }) : expansions = expansions ?? {};

  factory fromJson(Map<String, dynamic> j) => Game(
    id: j['id'] as String,
    kind: _byName(GameKind.values, j['kind'])!,
    playedAt: DateTime.parse(j['playedAt'] as String).toLocal(),
    players: [
      for (final p in j['players'] as List)
        PlayerSheet.fromJson((p as Map).cast()),
    ],
    expansions: {
      for (final e in (j['expansions'] as List?) ?? const [])
        if (_byName(Expansion.values, e) case final Expansion x) x,
    },
    conflict: ((j['conflict'] as num?) ?? 0).toInt().clamp(-capital, capital),
    suddenWin: _byName(Supremacy.values, j['suddenWin']),
    suddenWinner: (j['suddenWinner'] as num?)?.toInt(),
    note: j['note'] as String? ?? '',
  );

  static const capital = 9;

  final String id;
  final GameKind kind;
  final DateTime playedAt;
  final List<PlayerSheet> players;
  final Set<Expansion> expansions;

  /// Position du pion : positive quand le premier joueur avance.
  int conflict;

  /// Suprématie scientifique ou politique. La militaire se déduit du pion.
  Supremacy? suddenWin;
  int? suddenWinner;

  /// Remarque libre, saisie à l'enregistrement.
  String note;

  bool get hasDebts =>
      expansions.contains(Expansion.cities) ||
      expansions.contains(Expansion.edifice);

  List<Category> get categories => Category.forGame(kind, expansions);

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind.name,
    'playedAt': playedAt.toUtc().toIso8601String(),
    'players': [for (final p in players) p.toJson()],
    'expansions': [for (final e in expansions) e.name],
    'conflict': conflict,
    if (suddenWin != null) 'suddenWin': suddenWin!.name,
    if (suddenWinner != null) 'suddenWinner': suddenWinner,
    if (note.isNotEmpty) 'note': note,
  };

  Game copy() => Game.fromJson(toJson());
}
