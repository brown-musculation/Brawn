# Brawn

Application web de suivi de musculation, en français : programme au poids du corps ou en salle (153 exercices), séances avec charges, répétitions ou durées selon l'exercice, animation de chaque mouvement, chrono de repos, calendrier, courbe de poids avec tendance, mensurations, photos de progression et axes d'amélioration calculés.

Cette version est **synchronisée avec Supabase** : les comptes, séances, poids et photos sont enregistrés en ligne et retrouvés sur tous les appareils.

Fichiers : `index.html` (l'application), `supabase.sql`, `supabase-photos.sql`, `supabase-compte.sql` et `supabase-amis.sql` (base de données, photos, règles d'accès, suppression de compte, amis et messagerie), `manifest.webmanifest` et `icon-*.png` (icône d'écran d'accueil), `README.md`.

## Mise en route

### 1. Préparer Supabase (une seule fois)

1. Ouvre ton projet Supabase, puis **SQL Editor > New query**.
2. Colle tout le contenu de `supabase.sql` et clique sur **Run**. Le script crée les tables, les règles d'accès (Row Level Security) et la synchronisation en direct.
3. Dans le SQL Editor, exécute ensuite `supabase-photos.sql` de la même façon. Il crée le dossier de stockage des photos et limite chaque compte à 30 photos. Exécute enfin `supabase-amis.sql` pour activer les amis et la messagerie ; sans lui, le reste de l'application fonctionne.
   Si ta base existait avant l'ajout de la suppression de compte, exécute aussi `supabase-compte.sql`. Sur une nouvelle installation, `supabase.sql` le contient déjà.
4. Dans **Authentication > Sign In / Providers > Email**, règle la longueur minimale du mot de passe sur **10**.
5. Choisis le mode d'inscription :
   - « Confirm email » **activé** (par défaut) : chaque personne doit cliquer sur un lien reçu par e-mail avant de se connecter. C'est le plus sûr. Le service d'e-mail intégré de Supabase est limité à quelques messages par heure : pour un usage régulier, ajoute un fournisseur SMTP dans **Authentication > SMTP Settings**.
   - « Confirm email » **désactivé** : la connexion est immédiate après l'inscription, mais n'importe qui peut créer un compte avec une adresse e-mail qui n'est pas la sienne.
6. Dans **Authentication > URL Configuration**, renseigne **Site URL** et **Redirect URLs** avec l'adresse de ton site GitHub Pages (étape 2). Sans cela, le lien « Mot de passe oublié » ne revient pas sur l'application.

### 2. Publier sur GitHub Pages

1. Crée un dépôt GitHub et ajoute tous les fichiers à la racine (y compris `manifest.webmanifest` et les trois icônes).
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
- Les photos sont stockées dans Supabase Storage (dossier privé `photos`), réduites à 800 pixels avant l'envoi, avec une miniature dans la base. Chaque compte est limité à 30 photos. Le plan gratuit offre 1 Go de stockage de fichiers et 500 Mo de base : cela représente plusieurs milliers de photos au total. Les photos enregistrées avant cette version restent lisibles.
- Limite connue : le service de synchronisation en direct ne diffuse pas les suppressions. Une suppression faite sur un appareil apparaît sur les autres au prochain retour sur l'application ou au bout d'une minute.
- Le plan gratuit de Supabase met un projet en pause après une semaine sans activité.

## Publier une nouvelle version

La version est dans la balise `brawn-version`, au début de `index.html` (format `AAAA-MM-JJ.NN`). Augmente-la à chaque mise en ligne : les personnes qui ont l'application ouverte voient alors un bouton « Actualiser ». GitHub Pages peut mettre une dizaine de minutes à servir le nouveau fichier.

## Amis et messagerie

- Une demande d'ami se fait par identifiant exact et doit être acceptée avant tout message. Chacun peut refuser, retirer, bloquer ou signaler.
- Un ami ne voit que l'identifiant, le pseudo et ce qui lui est envoyé.
- Dans l'application, l'administrateur ne voit que les messages signalés. Les messages ne sont pas chiffrés de bout en bout : la personne qui gère le projet Supabase peut techniquement les lire dans la base.

## Fonctions

Inscription autonome avec programme créé selon l'objectif, le lieu, le niveau et le nombre de séances, conseils selon l'objectif, résumé de fin de séance, amis, messagerie et partage de séances, bibliothèque de 153 exercices (filtres « Sans matériel » et « Salle de sport »), séances modifiables, saisie adaptée à l'exercice (kg et répétitions, répétitions seules, secondes, minutes et distance) avec dernier résultat et record, animations, poids avec tendance (30 jours, 90 jours, tout), mensurations, photos avant et maintenant, axes d'amélioration (régularité, équilibre musculaire, progression, rythme de poids), signalements, mot de passe oublié, suppression de son compte.
