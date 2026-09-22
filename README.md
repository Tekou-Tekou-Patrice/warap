# KwataJob mobile

Application Flutter mobile de KwataJob, connectée au backend Spring Boot.

## Lancer l’application

Depuis un émulateur Android, le backend Spring Boot doit écouter sur le port
`8005`. L’application utilise par défaut `http://10.0.2.2:8005`.

```bash
flutter pub get
flutter run
```

Pour utiliser une autre adresse API :

```bash
flutter run --dart-define=API_URL=http://192.168.1.10:8005
```

Les écrans principaux sont reliés aux routes `/api/publications`, `/api/besoins`,
`/api/produits`, `/api/users` et `/api/wallets`.
