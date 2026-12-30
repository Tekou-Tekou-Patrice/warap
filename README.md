# KwataJob mobile

Application Flutter mobile de KwataJob, connectée au backend Spring Boot.

L’application rassemble un fil vertical de photos et de vidéos courtes, des
profils professionnels pour les travailleurs et les entreprises, les missions
et candidatures, ainsi qu’une boutique de produits. Les paiements et les
fonctions du portefeuille restent accessibles dans leur espace dédié.

Les comptes entreprise disposent aussi d’un espace de pilotage réservé :
suivi des produits, missions, candidatures, conversations clients et réactions
sur les réalisations, avec des raccourcis pour publier une offre, recruter,
présenter son activité et gérer les demandes. Elles peuvent aussi inviter des
ambassadeurs, définir leur commission et la réduction client. Les particuliers
reçoivent un code promo personnel et peuvent accepter ces invitations depuis
leur profil. Après acceptation, ils accèdent automatiquement à leur espace
ambassadeur pour consulter les entreprises partenaires et leurs commissions.
L’entreprise suit le total et le détail des commissions de chaque ambassadeur.

Les entreprises peuvent également publier des formations et des séminaires,
gratuits ou payants, avec une date, un mode de participation et une capacité.
Les participants s’inscrivent avec un court formulaire et peuvent saisir un
code promo; l’entreprise consulte les inscrits et peut fermer les inscriptions.

La publication permet de capturer une photo ou une vidéo avec la caméra, de
préparer une vidéo de 60 secondes maximum, de choisir une piste audio et de
régler le volume du son original et de la musique avant l’envoi.

Le lancement est prévu au Cameroun. Les textes de l’interface sont rédigés en
français standard et le thème utilise le vert, le jaune et le rouge.

## Lancer l’application

Depuis un émulateur Android, le backend Spring Boot doit écouter sur le port
`8005`. L’application utilise par défaut `http://10.0.2.2:8005`.
Les builds profile/release utilisent par défaut
`https://warap-onescompany.duckdns.org`. La valeur `API_URL` passée avec
`--dart-define` remplace toujours cette adresse.

```bash
flutter pub get
flutter run
```

Pour utiliser une autre adresse API :

```bash
flutter run --dart-define=API_URL=http://192.168.1.10:8005
```

Pour construire l’APK de release connecté au backend de production :

```bash
flutter build apk --release
```

Les écrans principaux sont reliés aux routes `/api/publications`, `/api/besoins`,
`/api/produits`, `/api/users` et `/api/wallets`.

## Notifications en temps réel et notifications push

Les notifications sont enregistrées par le backend et reçues en temps réel par
WebSocket. Firebase Cloud Messaging permet aussi de les recevoir lorsque
l’application est en arrière-plan ou fermée. Android est configuré pour le
projet Firebase `warap-a3e7c`; pour iOS, configurez une clé APNs dans Firebase.

Pour activer l’envoi FCM par le backend, placez la clé JSON d’un compte de
service ayant le rôle Firebase Cloud Messaging API Admin hors du dépôt
(Google Cloud Console > IAM et administration > Comptes de service), puis
démarrez Spring Boot dans PowerShell :

```powershell
Set-Location "C:\Users\patri\Desktop\spring boot\KwataJob"
$env:GOOGLE_APPLICATION_CREDENTIALS = "$HOME\.config\kwatajob\firebase-admin.json"
$env:FCM_ENABLED = "true"
$env:FIREBASE_PROJECT_ID = "warap-a3e7c"
.\mvnw.cmd spring-boot:run
```

Sur un téléphone Android connecté au même réseau que le PC, démarrez Flutter
avec l’adresse locale du backend :

```powershell
flutter run --dart-define=API_URL=http://10.199.120.175:8005
```

## Analytics Rise

KwataJob transmet à Rise les connexions, heartbeats (toutes les 30 secondes),
déconnexions, messages envoyés et principaux onglets utilisés. La clé Rise
n’est jamais incluse dans l’application Flutter : le backend Spring Boot la
garde côté serveur et relaie les événements.

Révoquez toute clé Rise partagée dans une conversation, puis créez-en une
nouvelle. Dans PowerShell, configurez cette nouvelle clé avant de lancer le
backend KwataJob :

```powershell
$env:RISE_ANALYTICS_URL = "http://localhost:8080"
$env:RISE_ANALYTICS_API_KEY = "<clé Rise régénérée>"
.\mvnw.cmd spring-boot:run
```

`RISE_ANALYTICS_URL` doit pointer vers le backend Rise accessible depuis le
serveur KwataJob. Pour Flutter, continuez à configurer `API_URL` avec l’adresse
du backend KwataJob; n’ajoutez pas la clé Rise à `--dart-define`, aux fichiers
Flutter ou à la configuration de l’application mobile.
