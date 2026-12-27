# Brawn

Application web de suivi de musculation, en français : programme au poids du corps ou en salle (153 exercices), séances avec séries et répétitions, chrono de repos, calendrier, courbe de poids avec tendance, photos de progression et axes d'amélioration calculés.

Cette version est **synchronisée avec Supabase** : les comptes, séances, poids et photos sont enregistrés en ligne et retrouvés sur tous les appareils.

Fichiers : `index.html` (l'application), `supabase.sql` (base de données et règles d'accès), `README.md`.

## Mise en route

### 1. Préparer Supabase (une seule fois)

1. Ouvre ton projet Supabase, puis **SQL Editor > New query**.
2. Colle tout le contenu de `supabase.sql` et clique sur **Run**. Le script crée les tables, les règles d'accès (Row Level Security) et la synchronisation en direct.
3. Dans **Authentication > Sign In / Providers > Email**, règle la longueur minimale du mot de passe sur **10**.
4. Choisis le mode d'inscription :
   - « Confirm email » **activé** (par défaut) : chaque personne doit cliquer sur un lien reçu par e-mail avant de se connecter. C'est le plus sûr. Le service d'e-mail intégré de Supabase est limité à quelques messages par heure : pour un usage régulier, ajoute un fournisseur SMTP dans **Authentication > SMTP Settings**.
   - « Confirm email » **désactivé** : la connexion est immédiate après l'inscription, mais n'importe qui peut créer un compte avec une adresse e-mail qui n'est pas la sienne.
5. Dans **Authentication > URL Configuration**, renseigne **Site URL** et **Redirect URLs** avec l'adresse de ton site GitHub Pages (étape 2). Sans cela, le lien « Mot de passe oublié » ne revient pas sur l'application.

### 2. Publier sur GitHub Pages

1. Crée un dépôt GitHub et ajoute `index.html`, `supabase.sql` et `README.md` à la racine.
2. **Settings > Pages > Build and deployment** : « Deploy from a branch », branche `main`, dossier `/ (root)`.
3. Le site est disponible à `https://TON-PSEUDO.github.io/NOM-DU-DEPOT/`.

### 3. Créer le compte administrateur

1. Ouvre le site et crée ton compte normalement (avec ton adresse e-mail).
2. Dans le SQL Editor, exécute en remplaçant l'adresse :

```sql
update public.profiles set role = 'admin' where email = 'TON_ADRESSE@exemple.ch';
```

3. Déconnecte-toi puis reconnecte-toi : tu arrives sur le tableau de bord.

L'administrateur voit la liste des comptes, les profils en lecture seule, les signalements, et peut supprimer un compte. Il ne peut pas modifier les données des utilisateurs.

## Configuration

L'URL du projet et la clé publique (`sb_publishable_...`) sont en haut du script de `index.html` (`SB_URL`, `SB_KEY`). La clé publique est faite pour être visible dans le navigateur. N'y mets **jamais** la clé `service_role` ou `secret`.

## Sécurité

- Les mots de passe sont gérés par Supabase Auth (hachage côté serveur).
- Les règles d'accès sont appliquées par la base de données : un utilisateur ne peut lire et écrire que ses propres données, et personne ne peut changer son rôle depuis l'application.
- L'administrateur peut lire toutes les données, y compris les photos, l'e-mail et la date de naissance des comptes. L'inscription le précise à l'utilisateur.
- Les photos sont stockées dans la base (réduites avant envoi). Le plan gratuit offre 500 Mo de base de données : compte quelques centaines de photos au total.
- Limite connue : le service de synchronisation en direct ne diffuse pas les suppressions. Une suppression faite sur un appareil apparaît sur les autres au prochain retour sur l'application ou au bout d'une minute.
- Le plan gratuit de Supabase met un projet en pause après une semaine sans activité.

## Fonctions

Inscription autonome, bibliothèque de 153 exercices (filtres « Sans matériel » et « Salle de sport »), séances modifiables, répétitions avec dernier résultat et record, poids avec tendance (30 jours, 90 jours, tout), photos avant et maintenant, axes d'amélioration (régularité, équilibre musculaire, progression, rythme de poids), signalements, mot de passe oublié.
