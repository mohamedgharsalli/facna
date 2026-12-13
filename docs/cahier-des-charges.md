# Cahier des charges — Smart Campus / Facna — Version 1

Généré par TieUp Developer le 3 décembre 2026.
Projet : https://tieupdeveloper.tech/fr/app/projects/DGzay4GFEPiFkrz5Pm4n
Étape 2 sur 6 (« Cahier des charges »).

**Important : ce document n'a pas été validé, aucun devis n'a été accepté, aucun acompte ni paiement n'a été effectué. La section tarifaire en bas est le prix que TieUp facturerait pour construire l'application — l'équipe étudiante construit l'application elle-même et ne paie rien.**

**Correction du 3 décembre 2026 (décision de l'équipe) : la géolocalisation (GPS) a été retirée du projet. La présence se fait uniquement par QR code renouvelé toutes les 60 secondes — c'est lui qui empêche la triche. Le GPS est imprécis dans les salles et ajoute de la complexité.**

## Titre
Smart Campus – FST Sidi Bouzid

## Présentation
Smart Campus est une application mobile Android (Flutter) pour la Faculté des Sciences et Techniques de Sidi Bouzid. Elle simplifie la vie universitaire autour de trois fonctions. La présence en cours se fait par un QR code renouvelé toutes les 60 secondes, avec un seul appareil par compte. Les tickets repas (Ftouri) sont numériques : ils sont payés en espèces au guichet, crédités par l'agent puis scannés au restaurant. Les notes sont importées par photo et OCR, puis consultées par les étudiants. L'inscription se fait par compte Gmail et photo de la carte étudiant ou professionnelle, validée par l'administration. L'application propose quatre profils : étudiant, enseignant, administration et agent de restauration. Elle est disponible en français et en arabe. Projet réalisé par l'équipe étudiante elle-même pour le hackathon du 5 décembre 2026.

- Type : MOBILE
- Secteur : Enseignement supérieur / vie universitaire
- Langues : fr, ar
- Public cible : Étudiants, enseignants, personnel administratif et agents de restauration de la Faculté des Sciences et Techniques de Sidi Bouzid

## Arborescence (20 pages)
1. Bienvenue (/onboarding) — Écran d'accueil et de présentation de l'application, avec choix de la langue. Sections : Logo de la faculté et nom Smart Campus, Présentation des trois fonctions, Choix de la langue (français / arabe), Bouton de connexion
2. Connexion (/auth/login) — Connexion par compte Gmail (Google Sign-In), avec liaison du compte à un seul appareil. Sections : Bouton Se connecter avec Google, Message en cas d'appareil non autorisé, Lien vers l'inscription
3. Inscription (/auth/register) — Création du compte : choix du profil, informations personnelles et photo de la carte étudiant ou professionnelle. Sections : Choix du profil (étudiant / enseignant / agent de restauration), Informations (nom, prénom, identifiant, filière ou département), Prise de photo de la carte, Acceptation des conditions et de la politique de confidentialité, Envoi de la demande
4. Inscription en attente (/auth/pending) — Indiquer que le compte attend la validation manuelle par l'administration. Sections : Statut de la demande, Motif en cas de refus, Bouton pour renvoyer la photo
5. Accueil étudiant (/student/home) — Tableau de bord de l'étudiant. Sections : Solde de tickets Ftouri, Raccourci Scanner la présence, Dernières notes publiées, Notifications récentes
6. Scanner la présence (/student/attendance/scan) — Scan du QR code tournant affiché par l'enseignant. Sections : Caméra de scan QR, Confirmation ou message d'erreur (QR expiré, appareil non autorisé)
7. Mes présences (/student/attendance/history) — Historique des présences de l'étudiant par matière. Sections : Filtre par matière, Liste des séances (présent / absent), Taux de présence
8. Mes tickets Ftouri (/student/tickets) — Consultation du solde et présentation du ticket numérique à scanner au restaurant. Sections : Solde de tickets, QR code du ticket à présenter à l'agent, Historique des crédits et des consommations
9. Mes notes (/student/grades) — Consultation des notes publiées. Sections : Filtre par semestre et matière, Liste des notes, Détail d'une note (type d'épreuve, date de publication)
10. Accueil enseignant (/teacher/home) — Tableau de bord de l'enseignant. Sections : Mes séances du jour, Raccourci Démarrer une séance de présence, Raccourci Importer des notes
11. Séance de présence (/teacher/attendance/session) — Affichage du QR code renouvelé toutes les 60 secondes, sur le téléphone ou au projecteur. Sections : Sélection de la matière et du groupe, QR code tournant avec compte à rebours de 60 s, Mode plein écran / projecteur, Compteur des étudiants présents en temps réel, Clôture de la séance
12. Liste de présence (/teacher/attendance/list) — Consultation des présences d'une séance. Sections : Liste des étudiants présents et absents, Export ou partage
13. Importer des notes (OCR) (/teacher/grades/import) — Photographier une feuille de notes, extraire les notes par OCR, les vérifier et les publier. Sections : Choix de la matière, du groupe et du type d'épreuve, Prise de photo de la feuille, Résultat de l'OCR sous forme de tableau éditable, Signalement des lignes douteuses, Validation et publication
14. Validation des inscriptions (/admin/registrations) — Vérification manuelle de la photo de la carte et validation ou refus des comptes. Sections : Liste des demandes en attente, Détail : informations et photo de la carte, Boutons Valider / Refuser avec motif
15. Suivi des présences (/admin/attendance) — Suivi global des présences par matière, groupe et étudiant. Sections : Filtres (période, matière, groupe), Statistiques de présence, Liste des absences
16. Gestion des utilisateurs (/admin/users) — Gestion des comptes, des rôles et réinitialisation de l'appareil associé. Sections : Recherche d'utilisateur, Rôle et statut du compte, Réinitialisation de l'appareil lié
17. Vente de tickets (/agent/credit) — Crédit du compte d'un étudiant après paiement en espèces au guichet. Sections : Recherche ou scan de l'étudiant, Saisie du nombre de tickets, Confirmation du crédit, Historique des ventes du jour
18. Contrôle des tickets (/agent/scan) — Scan du ticket numérique de l'étudiant au restaurant et décompte du solde. Sections : Caméra de scan, Résultat (valide / solde insuffisant / déjà utilisé), Compteur de repas servis
19. Notifications (/notifications) — Centre de notifications de l'utilisateur. Sections : Liste des notifications (nouvelle note, inscription validée, solde faible)
20. Profil et paramètres (/profile) — Informations du compte, langue et déconnexion. Sections : Informations personnelles, Choix de la langue, Politique de confidentialité, Déconnexion

## Fonctionnalités
- user_accounts (indispensable) — Inscription par compte Gmail et photo de la carte étudiant ou professionnelle, pour les quatre profils
- roles_permissions (indispensable) — Quatre profils aux droits distincts : étudiant, enseignant, administration, agent de restauration
- admin_dashboard (indispensable) — Espace administration : validation manuelle des inscriptions, suivi des présences et gestion des comptes
- file_uploads (indispensable) — Envoi de la photo de la carte à l'inscription et de la photo de la feuille de notes
- api_integration (indispensable) — Moteur OCR pour extraire les notes d'une feuille photographiée, et Google Sign-In pour l'authentification
- notifications_push (indispensable) — Alertes « nouvelle note publiée », « inscription validée » et « solde de tickets faible »
- multilingual (indispensable) — Interface en français (prioritaire) et en arabe avec affichage RTL, anglais prévu plus tard
- inventory (indispensable) — Gestion du solde de tickets Ftouri de chaque étudiant (crédit au guichet, débit au scan)
- search (recommandée) — Recherche d'étudiants pour l'administration et l'agent de restauration
- analytics (optionnelle) — Statistiques de présence et de repas servis pour l'administration
- offline_mode (optionnelle) — Scan des tickets au restaurant en cas de connexion instable, avec synchronisation ultérieure

## Modèle de données
- User : email (string), firstName (string), lastName (string), role (enum), idNumber (string), cardPhoto (image), status (enum), rejectionReason (text, optionnel), deviceId (string, optionnel), language (enum), group (relation, optionnel), createdAt (datetime)
- Group : name (string), program (string), level (string)
- Subject : name (string), code (string, optionnel), teacher (relation), groups (relation), semester (enum)
- AttendanceSession : subject (relation), group (relation), teacher (relation), startedAt (datetime), endedAt (datetime, optionnel), secret (string), isOpen (boolean)
- AttendanceRecord : session (relation), student (relation), scannedAt (datetime), deviceId (string), status (enum)
- TicketWallet : student (relation), balance (int), lowBalanceThreshold (int)
- TicketTransaction : wallet (relation), type (enum), quantity (int), amountCash (decimal, optionnel), agent (relation), createdAt (datetime)
- GradeSheet : subject (relation), group (relation), teacher (relation), examType (enum), photo (image), status (enum), publishedAt (datetime, optionnel)
- Grade : sheet (relation), student (relation), value (decimal, optionnel), ocrConfidence (decimal, optionnel), manuallyCorrected (boolean)
- Notification : user (relation), type (enum), message (text), read (boolean), createdAt (datetime)

## Design
Couleurs : #0D4C8C / #2BA6A0 — style sobre, simple et clair, institutionnel, reprenant le logo et les couleurs de la faculté. Logo fourni : oui.

## Contenus
Fournis par le client : oui · Rédaction : non · Photos d'illustration : non. À noter : le document indique « Logo fourni : oui » et « Contenus fournis par le client : oui », alors que la disponibilité du logo en bonne qualité figure aussi dans les points à confirmer ci-dessous.

## Intégrations
Google Sign-In (Gmail) ; Moteur OCR (ex. Google ML Kit Text Recognition) ; Firebase Cloud Messaging (notifications push) ; Scanner QR code (caméra).

## Stack technique
Template : mobile — Application mobile native Android en Flutter, demandée explicitement. Elle utilise la caméra (QR, photos), les notifications push et l'OCR embarqué. Un backend centralise les comptes, les rôles, les présences, les tickets et les notes.

## Points à confirmer
- Disponibilité du logo de la faculté en bonne qualité et codes exacts de ses couleurs : la palette proposée est provisoire
- Rédaction des textes de l'application (accueil, règles d'utilisation, mentions de confidentialité sur la photo de carte) : à confirmer par l'équipe
- Format des feuilles de notes à reconnaître (manuscrites ou imprimées, colonnes, identification des étudiants par numéro ou par nom)
- Procédure de changement d'appareil (téléphone perdu ou remplacé) : réinitialisation par l'administration ?
- Prix unitaire du ticket Ftouri, types de repas et seuil de l'alerte « solde faible »
- Les notes importées doivent-elles être validées par l'administration avant publication ?
- Source des listes d'étudiants, de groupes et de matières : saisie manuelle ou import depuis un fichier de la faculté
- Choix du backend (ex. Firebase) et hébergement des données personnelles
- Inscription des agents de restauration et des comptes administration : auto-inscription ou création par l'administration

## Hors périmètre
- Développement de l'application par TieUp : projet réalisé par l'équipe étudiante elle-même pour le hackathon, sans devis ni paiement
- Version iOS
- Langue anglaise au lancement (prévue plus tard)
- Paiement en ligne des tickets repas (paiement en espèces uniquement)
- Interconnexion avec le système d'information officiel de l'université
- Calcul des moyennes et délibérations

## Section tarifaire (affichée automatiquement par TieUp — NON acceptée, NON validée, NON payée)
VOTRE PROJET — Application mobile — Forfait à partir de 2 855 DT TTC. Votre demande correspond à « Application mobile », pas à un « Site vitrine » (à partir de 404 DT TTC). Ce qui le fait sortir du site vitrine : Comptes clients, Rôles et droits d'accès, Connexion à un service externe (API), Notifications push, Site multilingue, Gestion des stocks, Recherche. 20 pages · 16 comprises, 4 en supplément. Français, Arabe · 1 langue en supplément.

Fonctionnalités demandées : Comptes clients (Inclus), Rôles et droits d'accès (En option), Espace d'administration (Inclus), Envoi de fichiers (Inclus), Connexion à un service externe (API) (En option), Notifications push (Inclus), Site multilingue (En option), Gestion des stocks (En option), Recherche (En option). Suggestions non facturées : Statistiques de visite, Mode hors ligne.

Détail du prix (total original de TieUp, non recalculé après suppression du GPS) : Forfait Application mobile 7 999 DT ; Promotion « Promo Fin D'année » -70 % -5 599,300 DT ; 4 page(s) supplémentaire(s) 600 DT ; Option : Rôles et permissions 400 DT ; Option : Intégration API 600 DT ; Option : Multilingue 300 DT ; Option : Gestion de stock 400 DT ; Option : Recherche 200 DT ; Arrondi -0,540 DT ; Total HT 5 199,160 DT ; TVA (19 %) 987,840 DT ; Total TTC 6 187 DT.

Nom de domaine : « J'ai déjà un nom de domaine » ou « Achetez-le pour moi + 60 DT HT/an ». Hébergement : « Occupez-vous de tout + 450 DT HT + 90 DT HT/mois », « J'ai mon hébergeur, mettez-le en ligne pour moi + 450 DT HT », ou « Je le mets en ligne moi-même — Inclus ». La page indique : « Choisissez la mise en ligne ci-dessus pour finaliser votre prix avant de valider » et « Choisissez d'abord une option pour le nom de domaine » — aucune de ces options n'a été choisie.
