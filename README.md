# 7Helper

Compteur de points pour 7 Wonders et 7 Wonders Duel, partagé entre les membres d'un groupe.

- **7 Wonders** : 3 à 7 joueurs. Extensions à cocher : Leaders, Cities, Armada, Edifice.
- **Duel** : piste militaire, victoires immédiates. Extensions à cocher : Panthéon, Agora.
- Marche sans réseau. Les parties partent vers le groupe dès que le réseau revient.

Pour saisir vite un score, touche le champ : le clavier numérique s'ouvre. Garder le doigt sur + ou − fait défiler.

## Installer l'app

1. Onglet **Releases**, télécharger le dernier fichier `.apk` sur le téléphone Android et l'ouvrir.
2. Dans l'app, ouvrir les options (engrenage en bas à droite) et entrer le code du groupe.

Ensuite, les mises à jour se font depuis l'app : elle signale une nouvelle version à l'accueil, et le bouton est dans les options. La première fois, Android demande d'autoriser 7Helper à installer des applications.

La mise à jour lit les Releases du dépôt, qui doit donc rester public. Le code du groupe et la clé de signature ne doivent jamais y être déposés.

## Clé de signature

À faire une seule fois, dans **Settings > Secrets and variables > Actions > New repository secret** :

| Nom | Valeur |
| --- | --- |
| `KEYSTORE_BASE64` | la clé, en une ligne de texte |
| `KEYSTORE_PASSWORD` | son mot de passe |

Garder une copie de la clé hors de GitHub. Si elle est perdue, il faudra désinstaller l'app pour passer à une nouvelle version.

## Fonctionnement

- `lib/domain` : catégories, règles de calcul, égalités. Dart pur, testé.
- `lib/data` : stockage sur le téléphone et échange avec le serveur.
- `lib/screens` : les écrans.
- `supabase` : la base. Schéma `helper7`, rangé dans le projet Supabase `majungle` sans lien avec ses tables.

L'app n'accède à la base que par la fonction `helper7_sync`, qui exige le code du groupe. Seule l'empreinte du code est enregistrée. L'analyse de sécurité Supabase signale que cette fonction est appelable sans compte : c'est voulu.

Changer le code du groupe (tirer 12 lettres et chiffres au hasard, en majuscules) :

```sql
update helper7.groups set code_hash = encode(sha256('NOUVEAUCODE'), 'hex') where name = '7Helper';
```

Ajouter un membre :

```sql
update helper7.groups set members = members || 'Prénom' where name = '7Helper';
```

Si deux personnes modifient la même partie, la dernière version envoyée l'emporte.

Chaque fusion dans `main` lance les tests, compile l'APK et crée une Release.

7 Wonders et 7 Wonders Duel sont des jeux de Repos Production. Projet personnel sans lien avec l'éditeur, illustrations originales. Polices Marcellus et Alegreya Sans sous licence OFL.
