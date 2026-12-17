# Monde Ouvert — build sans installer Godot

Tu n'as besoin d'installer rien sur ton PC. GitHub compile le jeu pour toi.

## Étapes

1. Crée un compte gratuit sur https://github.com
2. Clique sur **New repository** (nom : `monde-ouvert`, privé ou public).
3. Dans le dépôt, clique sur **uploading an existing file** et glisse **tout le contenu du dossier `monde-ouvert`** (y compris le dossier caché `.github`).
   Si le dossier caché n'apparaît pas, utilise l'archive `monde-ouvert.zip` : décompresse-la et envoie son contenu.
4. Clique sur **Commit changes**.
5. Ouvre l'onglet **Actions**, choisis **Build Monde Ouvert**, puis **Run workflow**.
6. Attends 5 à 15 minutes que le build se termine (coche verte).
7. Dans la page du build, télécharge l'artifact **monde-ouvert** :
   - `monde-ouvert.apk` : à installer sur ton téléphone Android (autorise « installer des applis inconnues » pour ton navigateur ou gestionnaire de fichiers).
   - `monde-ouvert.exe` : à lancer sur PC Windows.

## Commandes du jeu

- **PC** : ZQSD ou WASD pour bouger, souris pour la caméra, Espace saut, Shift course, E entrer/sortir de la voiture, Ctrl frein à main, R recommencer.
- **Android** : joystick à gauche, boutons à droite (Saut, Cours, E, Frein). Glisse sur la moitié droite de l'écran pour tourner la caméra.

## En cas d'échec du build

Ouvre le build en échec, copie la ligne rouge d'erreur et envoie-la-moi : je corrige le code.
