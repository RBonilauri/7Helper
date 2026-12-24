/// Adresse et clé publique de la base partagée. Cette clé ne donne accès à
/// aucune partie : il faut aussi le code de groupe, qui n'est pas dans le dépôt.
const supabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://nwjmotbrndniygqkdlrs.supabase.co',
);
const supabaseKey = String.fromEnvironment(
  'SUPABASE_KEY',
  defaultValue: 'sb_publishable_ZLAtP8JeYCpr9JVtWPbBbw_0PK_8_IM',
);
