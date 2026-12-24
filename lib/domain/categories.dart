import 'package:material_ui/material_ui.dart';

enum GameKind {
  wonders('7 Wonders'),
  duel('Duel');

  new(this.label);
  final String label;
}

enum Expansion {
  leaders('Leaders', GameKind.wonders),
  cities('Cities', GameKind.wonders),
  armada('Armada', GameKind.wonders),
  edifice('Edifice', GameKind.wonders),
  pantheon('Panthéon', GameKind.duel),
  agora('Agora', GameKind.duel);

  new(this.label, this.kind);
  final String label;
  final GameKind kind;

  static List<Expansion> of(GameKind kind) =>
      values.where((e) => e.kind == kind).toList();
}

/// Une ligne de la feuille de score. Le nom de chaque valeur est enregistré
/// dans les parties : ne jamais en renommer une.
enum Category {
  military(
    'Conflits militaires',
    'Militaire',
    Color(0xFFA8281E),
    Glyph.shield,
    'Additionne tes jetons : 1, 3 ou 5 par victoire, moins 1 par défaite.',
    min: -99,
  ),
  naval(
    'Conflits navals',
    'Naval',
    Color(0xFF0F6673),
    Glyph.anchor,
    'Additionne tes jetons : 1, 3, 5 ou 7 par victoire, moins 1, 2 ou 3 par défaite.',
    min: -99,
  ),
  treasury(
    'Trésor',
    'Trésor',
    Color(0xFF85530A),
    Glyph.coin,
    'Entre tes pièces : 3 pièces valent 1 point.',
  ),
  debts(
    'Dettes',
    'Dettes',
    Color(0xFF5A5148),
    Glyph.debt,
    'Entre la valeur de tes jetons Dette : elle sera retirée du total.',
  ),
  wonder(
    'Merveille',
    'Merveille',
    Color(0xFF6B4021),
    Glyph.steps,
    'Les points des étapes construites.',
  ),
  civil(
    'Bâtiments civils',
    'Civils',
    Color(0xFF1F5FA8),
    Glyph.temple,
    'Les points de tes cartes bleues.',
  ),
  trade(
    'Commerces',
    'Commerces',
    Color(0xFF9A6200),
    Glyph.amphora,
    'Les points de tes cartes jaunes.',
  ),
  guild(
    'Guildes',
    'Guildes',
    Color(0xFF6A3A86),
    Glyph.star,
    'Les points de tes cartes violettes.',
  ),
  leaders(
    'Leaders',
    'Leaders',
    Color(0xFF7A5C6B),
    Glyph.crown,
    'Les points de tes cartes blanches.',
  ),
  cities(
    'Cartes noires',
    'Noires',
    Color(0xFF2B2B33),
    Glyph.mask,
    'Les points de tes cartes noires.',
  ),
  islands(
    'Chantier naval et îles',
    'Îles',
    Color(0xFF2B5F7A),
    Glyph.ship,
    'Les points du chantier naval et de tes cartes Île.',
  ),
  edifice(
    'Édifices',
    'Édifices',
    Color(0xFF8A3F5C),
    Glyph.arch,
    'Pions Participation moins jetons Dette de l’extension. Le total peut être négatif.',
    min: -99,
  ),
  science(
    'Sciences',
    'Sciences',
    Color(0xFF23602F),
    Glyph.compass,
    'Compte tes symboles, le calcul se fait seul. Place tes jokers sur le symbole de ton choix.',
  ),
  progress(
    'Progrès',
    'Progrès',
    Color(0xFF4B7F45),
    Glyph.token,
    'Les points de tes jetons Progrès.',
  ),
  divinities(
    'Divinités',
    'Divinités',
    Color(0xFF2F7C86),
    Glyph.sun,
    'Les points de tes Divinités.',
  ),
  temples(
    'Grands Temples',
    'Temples',
    Color(0xFFAD5A86),
    Glyph.column,
    'Nombre de Grands Temples : 5, 12 ou 21 points.',
    max: 3,
  ),
  senate(
    'Sénat',
    'Sénat',
    Color(0xFF6A62B8),
    Glyph.laurel,
    'Les points des Chambres que tu contrôles.',
  );

  new(
    this.label,
    this.short,
    this.color,
    this.glyph,
    this.hint, {
    this.min = 0,
    this.max = 199,
  });

  final String label;
  final String short;
  final Color color;
  final Glyph glyph;
  final String hint;
  final int min;
  final int max;

  static List<Category> forGame(GameKind kind, Set<Expansion> ext) =>
      switch (kind) {
        GameKind.wonders => [
          military,
          if (ext.contains(Expansion.armada)) naval,
          treasury,
          if (ext.contains(Expansion.cities)) debts,
          wonder,
          civil,
          trade,
          guild,
          if (ext.contains(Expansion.leaders)) leaders,
          if (ext.contains(Expansion.cities)) cities,
          if (ext.contains(Expansion.armada)) islands,
          if (ext.contains(Expansion.edifice)) edifice,
          science,
        ],
        // Avec Panthéon, les Grands Temples remplacent les Guildes.
        GameKind.duel => [
          civil,
          science,
          trade,
          if (!ext.contains(Expansion.pantheon)) guild,
          if (ext.contains(Expansion.pantheon)) temples,
          if (ext.contains(Expansion.pantheon)) divinities,
          wonder,
          progress,
          if (ext.contains(Expansion.agora)) senate,
          treasury,
          military,
        ],
      };
}

/// Pictogrammes dessinés pour l'app, sur une grille de 24.
enum Glyph {
  shield('M12 2l8 3v6c0 5.5-3.4 9.3-8 11-4.6-1.7-8-5.5-8-11V5z'),
  coin('M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18zM9 9h6v6H9z'),
  steps('M10 4h4v4h3v4h3v4h2v4H2v-4h2v-4h3V8h3z'),
  temple(
    'M12 3l10 5v2H2V8zM4 11h3v7H4zM10.5 11h3v7h-3zM17 11h3v7h-3zM2 19h20v2H2z',
  ),
  amphora(
    'M9 2h6v2h-1v2c3 1 5 4 5 7 0 4-3 6-4 7h1v2H8v-2h1c-1-1-4-3-4-7 0-3 2-6 5-7V4H9z',
  ),
  star(
    'M12 2l2.9 6.3 6.9.8-5.1 4.7 1.4 6.8L12 17.2 5.9 20.6l1.4-6.8L2.2 9.1l6.9-.8z',
  ),
  compass('M11 2h2v3l6 16h-2.2l-2.1-6H9.3l-2.1 6H5l6-16zM12 8l-2 5h4z'),
  tablet('M6 2h12v20H6zM8.5 6h7v1.8h-7zM8.5 10h7v1.8h-7zM8.5 14h5v1.8h-5z'),
  gear(
    'M10.5 2h3v3l2.2.9 2.1-2.1 2.1 2.1-2.1 2.1.9 2.2h3v3h-3l-.9 2.2 2.1 2.1-2.1 2.1-2.1-2.1-2.2.9v3h-3v-3l-2.2-.9-2.1 2.1-2.1-2.1 2.1-2.1-.9-2.2h-3v-3h3l.9-2.2L4.1 5.9l2.1-2.1 2.1 2.1 2.2-.9zM12 8.2a3.5 3.5 0 1 0 0 7 3.5 3.5 0 1 0 0-7z',
  ),
  token(
    'M12 2a10 10 0 1 0 0 20 10 10 0 1 0 0-20zM12 6l1.8 4 4.2.4-3.2 2.8 1 4.3L12 15.2l-3.8 2.3 1-4.3L6 10.4l4.2-.4z',
  ),
  anchor(
    'M12 2a3 3 0 0 1 1.2 5.7V10H17v2h-3.8v7.6c2.7-.5 4.6-2.3 5.1-4.6L16.5 16l3-4 2.5 4.5-1.8-.5C19.5 19.5 16 22 12 22s-7.5-2.5-8.2-6L2 16.5 4.5 12l3 4-1.8-1c.5 2.3 2.4 4.1 5.1 4.6V12H7v-2h3.8V7.7A3 3 0 0 1 12 2zM12 3.8a1.2 1.2 0 1 0 0 2.4 1.2 1.2 0 1 0 0-2.4z',
  ),
  debt('M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18zM7 10.5h10v3H7z'),
  crown('M2 6l5 4 5-7 5 7 5-4-2 11H4zM4 19h16v2H4z'),
  mask(
    'M3 5c6 2 12 2 18 0 .5 8-2.5 14-9 17C5.5 19 2.5 13 3 5zM6 10c1.5 2.5 3.5 2.5 5 1-1.5-1.5-3-2-5-1zM18 10c-1.5 2.5-3.5 2.5-5 1 1.5-1.5 3-2 5-1z',
  ),
  ship('M11 2h2l6 11h-6v2h9l-3 6H5l-3-6h9v-2H4z'),
  arch('M3 3h18v3H3zM4 7h16v14h-4v-6a4 4 0 0 0-8 0v6H4z'),
  sun(
    'M12 7a5 5 0 1 0 0 10 5 5 0 1 0 0-10zM11 1h2v4h-2zM11 19h2v4h-2zM1 11h4v2H1zM19 11h4v2h-4zM4.2 5.6l1.4-1.4 2.8 2.8-1.4 1.4zM15.6 17l1.4-1.4 2.8 2.8-1.4 1.4zM4.2 18.4L7 15.6l1.4 1.4-2.8 2.8zM15.6 7l2.8-2.8 1.4 1.4L17 8.4z',
  ),
  column(
    'M5 2h14v3H5zM7 6h2.5v12H7zM10.8 6h2.4v12h-2.4zM14.5 6H17v12h-2.5zM5 19h14v3H5z',
  ),
  laurel(
    'M12 2l9 6v2H3V8zM5 11h14v2H5zM7 14h10v2H7zM4 17h16v2H4zM2 20h20v2H2z',
  ),
  pyramid('M12 3l10 17H2z'),
  lighthouse('M12 1l3 3v3h1l1 6H7l1-6h1V4zM6 14h12l1 8H5z'),
  colossus(
    'M11 1h2v4h-2zM4.2 3.4l1.6-1 2.2 3.6-1.6 1zM19.8 3.4l-1.6-1L16 6l1.6 1zM12 7a5 5 0 0 1 5 5c0 2-1 3.5-2.5 4.5V18H18v4H6v-4h3.5v-1.5C8 15.5 7 14 7 12a5 5 0 0 1 5-5z',
  ),
  gardens('M8 3h8v5h3v6h3v8H2v-8h3V8h3zM10.5 22h3v-5a1.5 1.5 0 0 0-3 0z'),
  artemis(
    'M12 2l8 5H4zM5 8h2v9H5zM9 8h2v9H9zM13 8h2v9h-2zM17 8h2v9h-2zM3 18h18v2H3zM1 21h22v2H1z',
  ),
  mausoleum(
    'M12 1l2 3h2v2h2v2h2v2H4V8h2V6h2V4h2zM5 11h2v7H5zM11 11h2v7h-2zM17 11h2v7h-2zM3 19h18v3H3z',
  ),
  city('M3 21V9h4V5h3v4h4V3h4v8h3v10z'),
  swords(
    'M3 2l3 .5L20 17l-1.5 1.5L4 4zM21 2l-3 .5L4 17l1.5 1.5L20 4zM2 17l5 5-2 1-4-4zM22 17l-5 5 2 1 4-4z',
  );

  new(this.path);
  final String path;
}

enum Wonder {
  gizeh('Gizeh', Glyph.pyramid),
  alexandrie('Alexandrie', Glyph.lighthouse),
  rhodes('Rhodes', Glyph.colossus),
  babylone('Babylone', Glyph.gardens),
  olympie('Olympie', Glyph.temple),
  ephese('Éphèse', Glyph.artemis),
  halicarnasse('Halicarnasse', Glyph.mausoleum),
  rome('Rome', Glyph.city, Expansion.leaders),
  abouSimbel('Abou Simbel', Glyph.city, Expansion.leaders),
  byzance('Byzance', Glyph.city, Expansion.cities),
  petra('Pétra', Glyph.city, Expansion.cities),
  syracuse('Syracuse', Glyph.ship, Expansion.armada),
  ur('Ur', Glyph.city, Expansion.edifice),
  carthage('Carthage', Glyph.city, Expansion.edifice);

  new(this.label, this.glyph, [this.expansion]);
  final String label;
  final Glyph glyph;
  final Expansion? expansion;
}
