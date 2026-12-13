// ============================================================================
//  FACNA — Smart Campus — FST Sidi Bouzid
//  Application complète en UN SEUL fichier main.dart
//  ----------------------------------------------------------------------------
//  FONCTIONS (toutes les cas d'utilisation UML UC1 à UC18) :
//    UC1  S'inscrire (Gmail + photo de carte lue par l'IA Gemini)
//    UC2  Se connecter (écran animé AnimatedLogin, connexion par Gmail)
//    UC3  Marquer sa présence
//    UC4  Scanner le QR (caméra réelle + saisie manuelle du code)
//    UC5  Générer le QR de la séance (QR réel, change toutes les 60 s)
//    UC6  Consulter sa moyenne (Examen 70 % + TP 10 % + DS/TD 20 %)
//    UC7  Photographier la liste des notes
//    UC8  Convertir en tableau (OCR simulé, tableau modifiable)
//    UC9  Vérifier et envoyer les moyennes (chaque étudiant voit la sienne)
//    UC10 Corriger le tableau (lignes modifiables avant envoi)
//    UC11 Acheter des tickets (tarif selon la catégorie, paiement en espèces)
//    UC12 Vendre et envoyer des tickets (le vendeur vend, paiement en espèces)
//    UC13 Scanner le QR de l'acheteur (caméra réelle ou saisie)
//    UC14 Utiliser un ticket au restaurant (code ticket généré)
//    UC15 Valider le ticket (la cantine valide le code)
//    UC16 Offrir des tickets (par email ou par QR)
//    UC17 Valider une inscription (administrateur)
//    UC18 Gérer les comptes (administrateur : recherche, rôle, suppression)
//  + Chatbot Gemini + Profil avec QR personnel.
//  ----------------------------------------------------------------------------
//  INSTALLATION (Terminal, dans le dossier du projet) :
//    flutter pub add animated_login qr_flutter mobile_scanner image_picker http flutter_dotenv
//    flutter pub get
//  Permission caméra : dans android/app/src/main/AndroidManifest.xml, ajouter :
//    <uses-permission android:name="android.permission.CAMERA" />
//  Clé Gemini : dans le fichier .env à la racine du projet :
//    GEMINI_API_KEY=ta_cle_ici
//  Puis : remplacer lib/main.dart par ce fichier, puis Stop + Run
//  (jamais Hot Reload après un remplacement complet du fichier).
//  ----------------------------------------------------------------------------
//  COMPTES DE TEST (le mot de passe est libre, la connexion est par Gmail) :
//    Étudiant     : mohamedamine@example.com  (Mohamed Amine, 10 tickets)
//    Étudiant     : nourhen@example.com                (Nourhen, 5 tickets)
//    Étudiant     : mohamedali@example.com             (Mohamed Ali, 8 tickets)
//    Enseignant   : enseignant@example.com                (Prof. Sami Trabelsi)
//    Enseignant   : ines@fstsbz.rnu.tn                (Prof. Ines Rahmany)
//    Vendeur      : vendeur@fstsbz.rnu.tn              (Agent de l'administration — vendeur unique)
//    Cantine      : cantine@fstsbz.rnu.tn              (Agent Cantine)
//    Admin        : admin@fstsbz.rnu.tn                (Administrateur)
//  Inscriptions en attente (à valider par l'admin) :
//    nouveau@example.com , karim@fstsbz.rnu.tn
//  ----------------------------------------------------------------------------
//  DONNÉES : tout est en mémoire (aucun serveur). Les données d'exemple
//  (utilisateurs, cours, séances, notes, tarifs, transactions) sont dans
//  AppData. Le QR change toutes les 60 secondes : c'est l'anti-triche,
//  il n'y a PAS de GPS dans cette application.
// ============================================================================

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:animated_login/animated_login.dart';
import 'package:flutter/material.dart';
import 'package:flutter_face_capture/flutter_face_capture.dart';
// La classe FaceCaptureTheme existe dans le paquet mais n'est pas exportée
// (oubli de l'auteur) : on l'importe directement depuis son fichier source.
import 'package:flutter_face_capture/src/face_capture_theme.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

// Point d'entrée : voir mobile_app/lib/main.dart (charge .env puis lance FacnaApp).

// ==================== COULEURS DE LA FACULTÉ ====================
const Color kBlue = Color(0xFF0D4C8C);
const Color kTeal = Color(0xFF2BA6A0);
const Color kBlueLight = Color(0xFFE8F0F8);
const Color kTealLight = Color(0xFFE0F2F1);
const Color kGold = Color(0xFFA78F35);

// ==================== FONCTIONS UTILITAIRES ====================

/// Génère un code de séance du type FACNA-482913.
String generateCode() {
  final random = Random();
  final digits = 100000 + random.nextInt(900000);
  return 'FACNA-$digits';
}

/// Génère un code ticket du type TKT-7K2P9Q.
String generateTicketCode() {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final random = Random();
  final code = List.generate(6, (_) => chars[random.nextInt(chars.length)]).join();
  return 'TKT-$code';
}

/// Génère un identifiant QR utilisateur du type ETU-482913.
String generateUserQr(String prefix) {
  final random = Random();
  return '$prefix-${100000 + random.nextInt(900000)}';
}

/// Formate une date DateTime en « 05/12/2026 08:30 ».
String formatDateTime(DateTime d) {
  final day = d.day.toString().padLeft(2, '0');
  final month = d.month.toString().padLeft(2, '0');
  final hour = d.hour.toString().padLeft(2, '0');
  final minute = d.minute.toString().padLeft(2, '0');
  return '$day/$month/${d.year} $hour:$minute';
}

/// Formate une date DateTime en « 05/12/2026 ».
String formatDate(DateTime d) {
  final day = d.day.toString().padLeft(2, '0');
  final month = d.month.toString().padLeft(2, '0');
  return '$day/$month/${d.year}';
}

/// Formate une heure DateTime en « 08:30 ».
String formatHeure(DateTime d) {
  final hour = d.hour.toString().padLeft(2, '0');
  final minute = d.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

/// Formate un prix en dinars : 2.0 -> « 2 DT », 1.5 -> « 1.5 DT ».
String formatPrix(double prix) {
  if (prix == prix.truncateToDouble()) {
    return '${prix.toInt()} DT';
  }
  return '$prix DT';
}

/// Formate une moyenne sur 20 avec deux décimales : 13.85 -> « 13.85 / 20 ».
String formatMoyenne(double moyenne) {
  return '${moyenne.toStringAsFixed(2)} / 20';
}

/// Couleur de la moyenne : rouge si < 10, orange si < 12, vert sinon.
Color couleurMoyenne(double moyenne) {
  if (moyenne < 10) return Colors.red;
  if (moyenne < 12) return Colors.orange;
  return Colors.green;
}

/// Appréciation courte selon la moyenne.
String appreciationMoyenne(double moyenne) {
  if (moyenne >= 16) return 'Excellent';
  if (moyenne >= 14) return 'Très bien';
  if (moyenne >= 12) return 'Bien';
  if (moyenne >= 10) return 'Passable';
  return 'À améliorer';
}

// ============================================================================
//  MODÈLES UML — DIAGRAMME DE CLASSES
//  Utilisateur (abstraite) : Étudiant, Enseignant, Vendeur, Cantine,
//  Administrateur. Puis Cours, Séance, Présence, Note, TransactionTicket,
//  Tarif, ListeNotesImportée, LigneImportée.
// ============================================================================

/// Classe abstraite Utilisateur (UML).
/// Champs : id, nom, email, photoCarte, statutValidation, identifiantQR.
abstract class Utilisateur {
  final int id;
  String nom;
  final String email;
  String photoCarte;
  String statutValidation; // 'En attente' ou 'Validé'
  final String identifiantQR;
  String numeroInscription;
  String faculte;
  String niveau;
  Map<String, String> photosVisage; // photo du visage capturée (Face ID)
  bool visageVerifie; // vrai si la photo du visage est prise
  double scoreCorrespondance; // score IA de correspondance visage/carte (0-100)

  Utilisateur({
    required this.id,
    required this.nom,
    required this.email,
    this.photoCarte = '',
    this.statutValidation = 'En attente',
    required this.identifiantQR,
    this.numeroInscription = '',
    this.faculte = 'FST Sidi Bouzid',
    this.niveau = '',
    this.photosVisage = const <String, String>{},
    this.visageVerifie = false,
    this.scoreCorrespondance = 0,
  });

  /// Le rôle est fixé par chaque sous-classe.
  String get role;

  /// Vrai si le compte est validé par l'administrateur.
  bool get estValide => statutValidation == 'Validé';

  /// UC1 — Enregistre cet utilisateur dans la base en mémoire.
  void sInscrire() {
    final data = AppData();
    if (data.findByEmail(email) == null) {
      data.utilisateurs.add(this);
    }
  }

  /// UC2 — Recherche un utilisateur par son adresse Gmail.
  static Utilisateur? seConnecter(String email) {
    return AppData().findByEmail(email);
  }

  /// Résumé d'une ligne pour les listes de l'administrateur.
  String resume() {
    return '$nom — $email — $role — $statutValidation';
  }
}

/// Classe Étudiant (UML).
/// Champs : soldeTickets. Méthodes : marquerPrésence, consulterMoyenne,
/// utiliserTicket, offrirTickets.
class Etudiant extends Utilisateur {
  int soldeTickets;

  Etudiant({
    required super.id,
    required super.nom,
    required super.email,
    super.photoCarte,
    super.statutValidation,
    required super.identifiantQR,
    super.numeroInscription,
    super.faculte,
    super.niveau,
    this.soldeTickets = 0,
  });

  @override
  String get role => 'Étudiant';

  /// UC3 + UC4 — Marque la présence de l'étudiant pour une séance.
  /// Retourne un message : 'ok', 'deja', 'expire' ou 'invalide'.
  String marquerPresence(Seance seance, String code) {
    return AppData().marquerPresence(id, seance, code);
  }

  /// UC3 + UC4 — Marque la présence à partir du code scanné seulement
  /// (la séance est retrouvée par son code).
  String marquerPresenceParCode(String code) {
    return AppData().marquerPresenceParCode(id, code);
  }

  /// UC6 — Moyenne pondérée de l'étudiant pour un cours
  /// (TP 20 % + DS 30 % + Examen 50 %).
  double consulterMoyenne(int coursId) {
    return AppData().moyennePonderee(id, coursId);
  }

  /// UC6 — Moyenne générale sur tous les cours.
  double moyenneGenerale() {
    return AppData().moyenneGenerale(id);
  }

  /// UC14 — Utilise 1 ticket au restaurant.
  /// Retourne le code du ticket à présenter à la cantine,
  /// ou un message d'erreur si le solde est insuffisant.
  String utiliserTicket() {
    return AppData().utiliserTicket(id);
  }

  /// UC16 — Offre des tickets à un autre étudiant.
  /// Retourne un message de confirmation ou d'erreur.
  String offrirTickets(Etudiant destinataire, int quantite) {
    return AppData().offrirTickets(id, destinataire.id, quantite);
  }

  /// UC11 — Achète des tickets selon un tarif (paiement en espèces).
  /// Retourne un message de confirmation ou d'erreur.
  String acheterTickets(Tarif tarif) {
    return AppData().acheterTickets(id, tarif);
  }
}

/// Classe Enseignant (UML).
/// Méthodes : photographierNotes, vérifierTableau, envoyerMoyennes.
class Enseignant extends Utilisateur {
  Enseignant({
    required super.id,
    required super.nom,
    required super.email,
    super.photoCarte,
    super.statutValidation,
    required super.identifiantQR,
    super.numeroInscription,
    super.faculte,
    super.niveau,
  });

  @override
  String get role => 'Enseignant';

  /// UC7 + UC8 — Photographie la liste des notes et la convertit
  /// en tableau (OCR simulé) : une ligne par étudiant du cours.
  ListeNotesImportee photographierNotes(Cours cours) {
    return AppData().creerListeNotes(id, cours);
  }

  /// UC10 — Corrige une ligne du tableau importé.
  void corrigerLigne(LigneImportee ligne, double nouvelleValeur) {
    ligne.valeurLue = nouvelleValeur;
    ligne.corrige = true;
  }

  /// UC9 — Vérifie le tableau et l'envoie à l'administrateur :
  /// il publiera les notes quand le moment sera venu.
  String verifierEtEnvoyer(ListeNotesImportee liste) {
    return AppData().envoyerMoyennes(liste);
  }

  /// Liste des cours enseignés par cet enseignant.
  List<Cours> mesCours() {
    return AppData().cours.where((c) => c.enseignantId == id).toList();
  }
}

/// Classe Vendeur (UML).
/// Méthode : vendreTickets.
class Vendeur extends Utilisateur {
  Vendeur({
    required super.id,
    required super.nom,
    required super.email,
    super.photoCarte,
    super.statutValidation,
    required super.identifiantQR,
    super.numeroInscription,
    super.faculte,
    super.niveau,
  });

  @override
  String get role => 'Vendeur';

  /// UC12 + UC13 — Vend des tickets à un étudiant (paiement en espèces).
  /// Retourne un message de confirmation ou d'erreur.
  String vendreTickets(Etudiant acheteur, Tarif tarif) {
    return AppData().vendreTickets(id, acheteur.id, tarif);
  }
}

/// Classe Cantine (UML).
/// Méthode : validerTicket.
class Cantine extends Utilisateur {
  Cantine({
    required super.id,
    required super.nom,
    required super.email,
    super.photoCarte,
    super.statutValidation,
    required super.identifiantQR,
    super.numeroInscription,
    super.faculte,
    super.niveau,
  });

  @override
  String get role => 'Cantine';

  /// UC15 — Valide le ticket présenté par un étudiant (par son code).
  /// Retourne un message de confirmation ou d'erreur.
  String validerTicket(String codeTicket) {
    return AppData().validerTicketCode(codeTicket);
  }
}

/// Classe Administrateur (UML).
/// Méthodes : validerInscription, gérerComptes.
class Administrateur extends Utilisateur {
  Administrateur({
    required super.id,
    required super.nom,
    required super.email,
    super.photoCarte,
    super.statutValidation,
    required super.identifiantQR,
    super.numeroInscription,
    super.faculte,
    super.niveau,
  });

  @override
  String get role => 'Administrateur';

  /// UC17 — Valide l'inscription d'un utilisateur en attente.
  String validerInscription(Utilisateur utilisateur) {
    utilisateur.statutValidation = 'Validé';
    return 'Inscription de ${utilisateur.nom} validée.';
  }

  /// UC17 — Rejette (supprime) une inscription en attente.
  String rejeterInscription(Utilisateur utilisateur) {
    AppData().utilisateurs.remove(utilisateur);
    return 'Inscription de ${utilisateur.nom} rejetée.';
  }

  /// UC18 — Liste tous les comptes (avec recherche possible par la page).
  List<Utilisateur> gererComptes() {
    return AppData().utilisateurs;
  }

  /// UC18 — Supprime un compte.
  String supprimerCompte(Utilisateur utilisateur) {
    AppData().utilisateurs.remove(utilisateur);
    return 'Compte de ${utilisateur.nom} supprimé.';
  }

  /// UC18 — Change le rôle d'un compte (recrée l'utilisateur avec le rôle).
  Utilisateur changerRole(Utilisateur utilisateur, String nouveauRole) {
    final data = AppData();
    final remplacant = AppData().creerUtilisateurPourRole(
      nom: utilisateur.nom,
      email: utilisateur.email,
      role: nouveauRole,
      identifiantQR: utilisateur.identifiantQR,
      statutValidation: utilisateur.statutValidation,
      photoCarte: utilisateur.photoCarte,
      numeroInscription: utilisateur.numeroInscription,
      niveau: utilisateur.niveau,
      soldeTickets: utilisateur is Etudiant ? utilisateur.soldeTickets : 0,
    );
    data.utilisateurs.remove(utilisateur);
    data.utilisateurs.add(remplacant);
    return remplacant;
  }
}

/// Classe Cours (UML). Champs : id, matière.
class Cours {
  final int id;
  final String matiere;
  final int enseignantId;
  final int coefficient;
  final String salle;

  Cours({
    required this.id,
    required this.matiere,
    required this.enseignantId,
    this.coefficient = 1,
    this.salle = 'Amphi',
  });

  /// Nom de l'enseignant du cours.
  String nomEnseignant() {
    final ens = AppData().findById(enseignantId);
    return ens?.nom ?? '—';
  }

  /// Nombre d'étudiants ayant une note dans ce cours.
  int nombreEtudiantsNotes() {
    final ids = AppData()
        .notes
        .where((n) => n.coursId == id)
        .map((n) => n.etudiantId)
        .toSet();
    return ids.length;
  }
}

/// Classe Séance (UML).
/// Champs : id, date, salle, jour, heureDébut, heureFin, dateExpiration.
class Seance {
  final int id;
  final int coursId;
  final String date;
  final String salle;
  final String jour;
  final String heureDebut;
  final String heureFin;
  DateTime dateExpiration;
  String code;
  bool active;

  Seance({
    required this.id,
    required this.coursId,
    required this.date,
    required this.salle,
    required this.jour,
    required this.heureDebut,
    required this.heureFin,
    required this.dateExpiration,
    this.code = '',
    this.active = false,
  });

  /// Matière de la séance.
  String matiere() {
    return AppData().coursById(coursId)?.matiere ?? '—';
  }

  /// Vrai si la séance est encore valable (non expirée).
  bool get estValable => DateTime.now().isBefore(dateExpiration);

  /// Nombre d'étudiants présents à cette séance.
  int nombrePresents() {
    return AppData().presences.where((p) => p.seanceId == id).length;
  }

  /// Renouvelle le code QR de la séance (toutes les 60 secondes).
  void renouvelerCode() {
    code = generateCode();
    dateExpiration = DateTime.now().add(const Duration(seconds: 60));
    AppData().currentSessionCode = code;
    AppData().currentSeanceId = id;
  }
}

/// Classe Présence (UML).
/// Champs : id, horodatage, statut. Unicité (étudiant, séance).
class Presence {
  final int id;
  final int etudiantId;
  final int seanceId;
  final DateTime horodatage;
  final String statut; // 'Présent'
  final String code;

  Presence({
    required this.id,
    required this.etudiantId,
    required this.seanceId,
    required this.horodatage,
    this.statut = 'Présent',
    required this.code,
  });

  /// Nom de l'étudiant présent.
  String nomEtudiant() {
    return AppData().findById(etudiantId)?.nom ?? '—';
  }

  /// Matière de la séance concernée.
  String matiereSeance() {
    final seance = AppData().seanceById(seanceId);
    if (seance == null) return '—';
    return seance.matiere();
  }
}

/// Classe Note (UML).
/// Champs : id, typeEvaluation, valeur, moyenne, statut.
class Note {
  final int id;
  final int etudiantId;
  final int coursId;
  final String typeEvaluation; // 'TP' | 'DS' | 'Examen'
  double valeur;
  String statut; // 'Brouillon' | 'Publiée'

  Note({
    required this.id,
    required this.etudiantId,
    required this.coursId,
    required this.typeEvaluation,
    required this.valeur,
    this.statut = 'Publiée',
  });

  /// Nom de l'étudiant concerné.
  String nomEtudiant() {
    return AppData().findById(etudiantId)?.nom ?? '—';
  }

  /// Matière concernée.
  String matiere() {
    return AppData().coursById(coursId)?.matiere ?? '—';
  }
}

/// Classe TransactionTicket (UML).
/// Champs : id, type, quantité, montant, date.
class TransactionTicket {
  final int id;
  final String type; // 'Achat' | 'Vente' | 'Offre' | 'Utilisation'
  final int quantite;
  final double montant;
  final String date;
  final int emetteurId;
  final int destinataireId;
  final String code; // code du ticket (pour la validation à la cantine)
  String statut; // 'Validé' | 'En attente'

  TransactionTicket({
    required this.id,
    required this.type,
    required this.quantite,
    required this.montant,
    required this.date,
    required this.emetteurId,
    required this.destinataireId,
    this.code = '',
    this.statut = 'Validé',
  });

  /// Nom de l'émetteur (celui qui paie / offre / vend).
  String nomEmetteur() {
    return AppData().findById(emetteurId)?.nom ?? '—';
  }

  /// Nom du destinataire (celui qui reçoit).
  String nomDestinataire() {
    return AppData().findById(destinataireId)?.nom ?? '—';
  }

  /// Icône selon le type de transaction.
  String libelle() {
    switch (type) {
      case 'Achat':
        return 'Achat de $quantite tickets';
      case 'Vente':
        return 'Vente de $quantite tickets';
      case 'Offre':
        return 'Offre de $quantite tickets';
      case 'Utilisation':
        return 'Utilisation de $quantite ticket';
      default:
        return '$type — $quantite tickets';
    }
  }
}

/// Classe Tarif (UML).
/// Champs : id, catégorie, quantité, prix.
/// Étudiant : 5 tickets = 1 dinar. Personnel : 5 tickets = 2 dinars.
class Tarif {
  final int id;
  final String categorie; // 'Étudiant' | 'Personnel'
  final int quantite;
  final double prix;

  Tarif({
    required this.id,
    required this.categorie,
    required this.quantite,
    required this.prix,
  });

  /// Prix d'un seul ticket pour ce tarif.
  double get prixUnitaire => quantite == 0 ? 0 : prix / quantite;

  /// Libellé complet : « 5 tickets — 1 DT (Étudiant) ».
  String libelle() {
    return '$quantite tickets — ${formatPrix(prix)} ($categorie)';
  }
}

/// Classe ListeNotesImportée (UML).
/// Champs : id, photo, dateImport, statut.
class ListeNotesImportee {
  final int id;
  final int enseignantId;
  final int coursId;
  String typeEvaluation; // 'TP' | 'DS' | 'Examen' (modifiable avant envoi)
  final String photo;
  final String dateImport;
  String statut; // 'En cours' | 'Vérifiée' | 'Envoyée' | 'Publiée'
  final List<LigneImportee> lignes;

  ListeNotesImportee({
    required this.id,
    required this.enseignantId,
    required this.coursId,
    required this.typeEvaluation,
    required this.photo,
    required this.dateImport,
    this.statut = 'En cours',
    required this.lignes,
  });

  /// Matière concernée par la liste.
  String matiere() {
    return AppData().coursById(coursId)?.matiere ?? '—';
  }

  /// Nombre de lignes corrigées par l'enseignant.
  int nombreCorrigees() {
    return lignes.where((l) => l.corrige).length;
  }

  /// Vrai si toutes les lignes ont une valeur valable (0 à 20).
  bool get valeursValables {
    for (final l in lignes) {
      if (l.valeurLue < 0 || l.valeurLue > 20) return false;
    }
    return true;
  }
}

/// Classe LigneImportée (UML).
/// Champs : id, nomLu, valeurLue, étudiantAssocié, corrigé.
class LigneImportee {
  final int id;
  final String nomLu;
  double valeurLue;
  final String etudiantAssocie; // email de l'étudiant
  bool corrige;

  LigneImportee({
    required this.id,
    required this.nomLu,
    required this.valeurLue,
    required this.etudiantAssocie,
    this.corrige = false,
  });

  /// Nom de l'étudiant associé (ou le nom lu si introuvable).
  String nomEtudiant() {
    final etu = AppData().findByEmail(etudiantAssocie);
    return etu?.nom ?? nomLu;
  }
}

/// Créneau de l'emploi du temps hebdomadaire (fixé par l'administrateur).
/// Champs : id, jour, heureDebut, heureFin, matiere, salle, enseignant, groupe.
class CreneauEmploi {
  final int id;
  final String jour; // 'Lundi' | 'Mardi' | 'Mercredi' | 'Jeudi' | 'Vendredi' | 'Samedi'
  final String heureDebut; // '08:30'
  final String heureFin; // '10:00'
  final String matiere;
  final String salle;
  final String enseignant;
  final String groupe; // 'SI2-Gr1'

  CreneauEmploi({
    required this.id,
    required this.jour,
    required this.heureDebut,
    required this.heureFin,
    required this.matiere,
    required this.salle,
    this.enseignant = '',
    this.groupe = 'SI2-Gr1',
  });

  /// Libellé : « Lundi 08:30–10:00 — TP Programation java (Labo Telecom2) ».
  String libelle() {
    return '$jour $heureDebut–$heureFin — $matiere ($salle)';
  }
}

/// Évaluation planifiée : DS, TP ou Examen (fixée par l'administrateur).
/// Champs : id, type, matiere, date, heureDebut, heureFin, salle, groupe.
class Evaluation {
  final int id;
  final String type; // 'DS' | 'TP' | 'Examen'
  final String matiere;
  final String date; // '2026-12-10'
  final String heureDebut;
  final String heureFin;
  final String salle;
  final String groupe; // 'SI2-Gr1'

  Evaluation({
    required this.id,
    required this.type,
    required this.matiere,
    required this.date,
    required this.heureDebut,
    required this.heureFin,
    required this.salle,
    this.groupe = 'SI2-Gr1',
  });

  /// Libellé : « TP — Services des réseaux — 2026-12-10 10:10 (Info 3) ».
  String libelle() {
    return '$type — $matiere — $date $heureDebut ($salle)';
  }
}

/// Annonce publiée par l'administrateur (visible sur l'accueil étudiant).
/// Champs : id, titre, message, date.
class Annonce {
  final int id;
  final String titre;
  final String message;
  final String date; // '2026-12-05'

  Annonce({
    required this.id,
    required this.titre,
    required this.message,
    required this.date,
  });
}

// ============================================================================
//  DONNÉES EN MÉMOIRE — AppData (singleton)
//  Toute l'application lit et modifie ces listes. Aucun serveur.
// ============================================================================
class AppData {
  static final AppData _instance = AppData._internal();
  factory AppData() => _instance;

  AppData._internal() {
    _remplirDonneesExemple();
  }

  Utilisateur? currentUser;
  final List<Utilisateur> utilisateurs = [];
  final List<Cours> cours = [];
  final List<Seance> seances = [];
  final List<Presence> presences = [];
  final List<Note> notes = [];
  final List<TransactionTicket> transactions = [];
  final List<Tarif> tarifs = [];
  final List<ListeNotesImportee> listesNotes = [];
  final List<CreneauEmploi> emploiDuTemps = [];
  final List<Evaluation> evaluations = [];
  final List<Annonce> annonces = [];

  /// Code QR de la séance en cours (change toutes les 60 s).
  String currentSessionCode = '';

  /// Identifiant de la séance en cours.
  int currentSeanceId = 0;

  /// QR du vendeur (agent de l'administration) : change toutes les 30 s.
  /// L'étudiant paie en espèces puis scanne ce QR pour recevoir ses tickets.
  String currentSellerQr = '';
  DateTime sellerQrExpiration = DateTime.now();

  /// Renouvelle le QR du vendeur (toutes les 30 secondes).
  /// Retourne le contenu du QR : « FACNA-VENDEUR-<id>-<code> ».
  String renouvelerCodeVendeur(int vendeurId) {
    final code = 100000 + Random().nextInt(900000);
    currentSellerQr = 'FACNA-VENDEUR-$vendeurId-$code';
    sellerQrExpiration = DateTime.now().add(const Duration(seconds: 30));
    return currentSellerQr;
  }

  /// Achat par scan du QR vendeur : vérifie le QR (vendeur + code + 30 s)
  /// puis vend les tickets à l'étudiant. Retourne 'ok' ou un message d'erreur.
  String acheterParQrVendeur(String qrData, Etudiant etu, Tarif tarif) {
    if (qrData != currentSellerQr ||
        DateTime.now().isAfter(sellerQrExpiration)) {
      return 'QR vendeur invalide ou expiré. Demandez au vendeur d’actualiser son QR.';
    }
    final parties = qrData.split('-');
    if (parties.length < 4) return 'QR vendeur invalide.';
    final vendeurId = int.tryParse(parties[2]);
    if (vendeurId == null) return 'QR vendeur invalide.';
    return vendreTickets(vendeurId, etu.id, tarif);
  }

  int _nextId = 100;
  int nextId() => _nextId++;

  // ------------------------- DONNÉES D'EXEMPLE -------------------------

  void _remplirDonneesExemple() {
    // ---- Utilisateurs ----
    utilisateurs.addAll([
      Etudiant(
        id: 1,
        nom: 'Mohamed Amine',
        email: 'mohamedamine@example.com',
        identifiantQR: 'ETU-001',
        statutValidation: 'Validé',
        numeroInscription: 'L2SI-2024-001',
        niveau: 'L2 SI',
        soldeTickets: 10,
        photoCarte: 'carte_mohamed_amine.jpg',
      ),
      Etudiant(
        id: 2,
        nom: 'Nourhen Mansouri',
        email: 'nourhen@example.com',
        identifiantQR: 'ETU-002',
        statutValidation: 'Validé',
        numeroInscription: 'L2SI-2024-002',
        niveau: 'L2 SI',
        soldeTickets: 5,
        photoCarte: 'carte_nourhen.jpg',
      ),
      Etudiant(
        id: 3,
        nom: 'Mohamed Ali',
        email: 'mohamedali@example.com',
        identifiantQR: 'ETU-003',
        statutValidation: 'Validé',
        numeroInscription: 'L2SI-2024-003',
        niveau: 'L2 SI',
        soldeTickets: 8,
        photoCarte: 'carte_mohamed_ali.jpg',
      ),
      Etudiant(
        id: 4,
        nom: 'Aziz Ben Salah',
        email: 'aziz@example.com',
        identifiantQR: 'ETU-004',
        statutValidation: 'Validé',
        numeroInscription: 'L2SI-2024-004',
        niveau: 'L2 SI',
        soldeTickets: 0,
      ),
      Etudiant(
        id: 5,
        nom: 'Youssef Labidli',
        email: 'youssef@example.com',
        identifiantQR: 'ETU-005',
        statutValidation: 'Validé',
        numeroInscription: 'L2SI-2024-005',
        niveau: 'L2 SI',
        soldeTickets: 12,
      ),
      Etudiant(
        id: 6,
        nom: 'Sara Ben Salah',
        email: 'sara@example.com',
        identifiantQR: 'ETU-006',
        statutValidation: 'Validé',
        numeroInscription: 'L2SI-2024-006',
        niveau: 'L2 SI',
        soldeTickets: 3,
      ),
      Enseignant(
        id: 7,
        nom: 'Prof. Sami Trabelsi',
        email: 'enseignant@example.com',
        identifiantQR: 'ENS-001',
        statutValidation: 'Validé',
        numeroInscription: 'ENS-2020-001',
        niveau: 'Enseignant',
        photoCarte: 'carte_prof_sami.jpg',
      ),
      Enseignant(
        id: 8,
        nom: 'Prof. Ines Rahmany',
        email: 'ines@fstsbz.rnu.tn',
        identifiantQR: 'ENS-002',
        statutValidation: 'Validé',
        numeroInscription: 'ENS-2019-002',
        niveau: 'Enseignant',
        photoCarte: 'carte_prof_ines.jpg',
      ),
      Vendeur(
        id: 9,
        nom: 'Agent Vendeur',
        email: 'vendeur@fstsbz.rnu.tn',
        identifiantQR: 'VEN-001',
        statutValidation: 'Validé',
        numeroInscription: 'VEN-2023-001',
        niveau: 'Personnel',
      ),
      Cantine(
        id: 10,
        nom: 'Agent Cantine',
        email: 'cantine@fstsbz.rnu.tn',
        identifiantQR: 'CAN-001',
        statutValidation: 'Validé',
        numeroInscription: 'CAN-2023-001',
        niveau: 'Personnel',
      ),
      Administrateur(
        id: 11,
        nom: 'Admin FST',
        email: 'admin@fstsbz.rnu.tn',
        identifiantQR: 'ADM-001',
        statutValidation: 'Validé',
        numeroInscription: 'ADM-2020-001',
        niveau: 'Administration',
      ),
      Etudiant(
        id: 12,
        nom: 'Nouvel Étudiant',
        email: 'nouveau@example.com',
        identifiantQR: 'ETU-007',
        statutValidation: 'En attente',
        numeroInscription: 'L2SI-2024-007',
        niveau: 'L2 SI',
        soldeTickets: 0,
        photoCarte: 'carte_nouveau.jpg',
      ),
      Enseignant(
        id: 13,
        nom: 'Prof. Karim Haddad',
        email: 'karim@fstsbz.rnu.tn',
        identifiantQR: 'ENS-003',
        statutValidation: 'En attente',
        numeroInscription: 'ENS-2024-003',
        niveau: 'Enseignant',
        photoCarte: 'carte_prof_karim.jpg',
      ),
    ]);

    // ---- Cours ----
    cours.addAll([
      Cours(id: 1, matiere: 'Développement Mobile', enseignantId: 7, coefficient: 2, salle: 'Amphi'),
      Cours(id: 2, matiere: 'Programmation Java', enseignantId: 7, coefficient: 2, salle: 'Info 2'),
      Cours(id: 3, matiere: 'Services des Réseaux', enseignantId: 8, coefficient: 2, salle: 'Info 3'),
      Cours(id: 4, matiere: 'Ingénierie des Bases de Données', enseignantId: 8, coefficient: 2, salle: 'Info 6'),
      Cours(id: 5, matiere: 'Probabilités et Statistiques', enseignantId: 8, coefficient: 1, salle: 'Amphi'),
      Cours(id: 6, matiere: 'Conception des Systèmes d\u2019Information', enseignantId: 7, coefficient: 2, salle: 'Salle 1'),
      Cours(id: 7, matiere: 'Théorie des Langages et Automates', enseignantId: 8, coefficient: 1, salle: 'Salle 2'),
      Cours(id: 8, matiere: 'Gestion d\u2019Entreprise', enseignantId: 7, coefficient: 1, salle: 'Amphi'),
    ]);

    // ---- Séances ----
    final maintenant = DateTime.now();
    seances.addAll([
      Seance(
        id: 1,
        coursId: 1,
        date: '2026-12-05',
        salle: 'Amphi',
        jour: 'Samedi',
        heureDebut: '08:30',
        heureFin: '10:00',
        dateExpiration: maintenant.add(const Duration(hours: 2)),
        code: 'FACNA-248001',
        active: true,
      ),
      Seance(
        id: 2,
        coursId: 2,
        date: '2026-12-05',
        salle: 'Info 2',
        jour: 'Samedi',
        heureDebut: '10:15',
        heureFin: '11:45',
        dateExpiration: maintenant.add(const Duration(hours: 4)),
        code: 'FACNA-248002',
      ),
      Seance(
        id: 3,
        coursId: 3,
        date: '2026-12-04',
        salle: 'Info 3',
        jour: 'Vendredi',
        heureDebut: '10:10',
        heureFin: '11:40',
        dateExpiration: maintenant.subtract(const Duration(hours: 1)),
        code: 'FACNA-248003',
      ),
      Seance(
        id: 4,
        coursId: 4,
        date: '2026-12-04',
        salle: 'Info 6',
        jour: 'Vendredi',
        heureDebut: '08:30',
        heureFin: '10:00',
        dateExpiration: maintenant.subtract(const Duration(hours: 3)),
        code: 'FACNA-248004',
      ),
      Seance(
        id: 5,
        coursId: 6,
        date: '2026-12-05',
        salle: 'Salle 1',
        jour: 'Samedi',
        heureDebut: '13:30',
        heureFin: '15:00',
        dateExpiration: maintenant.add(const Duration(hours: 6)),
        code: 'FACNA-248005',
      ),
    ]);
    currentSessionCode = 'FACNA-248001';
    currentSeanceId = 1;

    // ---- Présences (historique) ----
    presences.addAll([
      Presence(id: 1, etudiantId: 1, seanceId: 3, horodatage: maintenant.subtract(const Duration(hours: 2)), code: 'FACNA-248003'),
      Presence(id: 2, etudiantId: 2, seanceId: 3, horodatage: maintenant.subtract(const Duration(hours: 2)), code: 'FACNA-248003'),
      Presence(id: 3, etudiantId: 3, seanceId: 3, horodatage: maintenant.subtract(const Duration(hours: 2)), code: 'FACNA-248003'),
      Presence(id: 4, etudiantId: 1, seanceId: 4, horodatage: maintenant.subtract(const Duration(hours: 4)), code: 'FACNA-248004'),
      Presence(id: 5, etudiantId: 2, seanceId: 4, horodatage: maintenant.subtract(const Duration(hours: 4)), code: 'FACNA-248004'),
      Presence(id: 6, etudiantId: 5, seanceId: 4, horodatage: maintenant.subtract(const Duration(hours: 4)), code: 'FACNA-248004'),
      Presence(id: 7, etudiantId: 6, seanceId: 4, horodatage: maintenant.subtract(const Duration(hours: 4)), code: 'FACNA-248004'),
    ]);

    // ---- Notes (TP / DS / Examen) ----
    notes.addAll([
      // Mohamed Amine — Développement Mobile
      Note(id: 1, etudiantId: 1, coursId: 1, typeEvaluation: 'TP', valeur: 15.0),
      Note(id: 2, etudiantId: 1, coursId: 1, typeEvaluation: 'DS', valeur: 14.5),
      Note(id: 3, etudiantId: 1, coursId: 1, typeEvaluation: 'Examen', valeur: 13.0),
      // Mohamed Amine — Programmation Java
      Note(id: 4, etudiantId: 1, coursId: 2, typeEvaluation: 'TP', valeur: 16.0),
      Note(id: 5, etudiantId: 1, coursId: 2, typeEvaluation: 'DS', valeur: 12.0),
      Note(id: 6, etudiantId: 1, coursId: 2, typeEvaluation: 'Examen', valeur: 14.0),
      // Mohamed Amine — Services des Réseaux
      Note(id: 7, etudiantId: 1, coursId: 3, typeEvaluation: 'TP', valeur: 13.5),
      Note(id: 8, etudiantId: 1, coursId: 3, typeEvaluation: 'DS', valeur: 11.0),
      Note(id: 9, etudiantId: 1, coursId: 3, typeEvaluation: 'Examen', valeur: 12.5),
      // Mohamed Amine — Bases de Données (TP + DS seulement, pas encore d'examen)
      Note(id: 10, etudiantId: 1, coursId: 4, typeEvaluation: 'TP', valeur: 14.0),
      Note(id: 11, etudiantId: 1, coursId: 4, typeEvaluation: 'DS', valeur: 15.0),
      // Nourhen — Développement Mobile
      Note(id: 12, etudiantId: 2, coursId: 1, typeEvaluation: 'TP', valeur: 13.0),
      Note(id: 13, etudiantId: 2, coursId: 1, typeEvaluation: 'DS', valeur: 12.0),
      Note(id: 14, etudiantId: 2, coursId: 1, typeEvaluation: 'Examen', valeur: 11.5),
      // Nourhen — Programmation Java
      Note(id: 15, etudiantId: 2, coursId: 2, typeEvaluation: 'TP', valeur: 14.0),
      Note(id: 16, etudiantId: 2, coursId: 2, typeEvaluation: 'DS', valeur: 13.5),
      // Mohamed Ali — Développement Mobile
      Note(id: 17, etudiantId: 3, coursId: 1, typeEvaluation: 'TP', valeur: 12.0),
      Note(id: 18, etudiantId: 3, coursId: 1, typeEvaluation: 'DS', valeur: 10.5),
      Note(id: 19, etudiantId: 3, coursId: 1, typeEvaluation: 'Examen', valeur: 11.0),
      // Aziz — Programmation Java
      Note(id: 20, etudiantId: 4, coursId: 2, typeEvaluation: 'TP', valeur: 9.0),
      Note(id: 21, etudiantId: 4, coursId: 2, typeEvaluation: 'DS', valeur: 8.5),
      // Youssef — Services des Réseaux
      Note(id: 22, etudiantId: 5, coursId: 3, typeEvaluation: 'TP', valeur: 16.5),
      Note(id: 23, etudiantId: 5, coursId: 3, typeEvaluation: 'DS', valeur: 15.0),
      Note(id: 24, etudiantId: 5, coursId: 3, typeEvaluation: 'Examen', valeur: 17.0),
      // Sara — Développement Mobile
      Note(id: 25, etudiantId: 6, coursId: 1, typeEvaluation: 'TP', valeur: 17.0),
      Note(id: 26, etudiantId: 6, coursId: 1, typeEvaluation: 'DS', valeur: 16.0),
      Note(id: 27, etudiantId: 6, coursId: 1, typeEvaluation: 'Examen', valeur: 15.5),
    ]);

    // ---- Tarifs Ftouri ----
    // Étudiant : 5 tickets = 1 dinar. Personnel : 5 tickets = 2 dinars.
    tarifs.addAll([
      Tarif(id: 1, categorie: 'Étudiant', quantite: 5, prix: 1.0),
      Tarif(id: 2, categorie: 'Étudiant', quantite: 10, prix: 2.0),
      Tarif(id: 3, categorie: 'Étudiant', quantite: 20, prix: 4.0),
      Tarif(id: 4, categorie: 'Personnel', quantite: 5, prix: 2.0),
      Tarif(id: 5, categorie: 'Personnel', quantite: 10, prix: 4.0),
      Tarif(id: 6, categorie: 'Personnel', quantite: 20, prix: 8.0),
    ]);

    // ---- Transactions (historique) ----
    transactions.addAll([
      TransactionTicket(id: 1, type: 'Achat', quantite: 10, montant: 2.0, date: '2026-12-01', emetteurId: 1, destinataireId: 1),
      TransactionTicket(id: 2, type: 'Vente', quantite: 5, montant: 1.0, date: '2026-12-02', emetteurId: 9, destinataireId: 2),
      TransactionTicket(id: 3, type: 'Offre', quantite: 2, montant: 0, date: '2026-12-02', emetteurId: 1, destinataireId: 2),
      TransactionTicket(id: 4, type: 'Utilisation', quantite: 1, montant: 0, date: '2026-12-03', emetteurId: 3, destinataireId: 10, code: 'TKT-A1B2C3', statut: 'Validé'),
      TransactionTicket(id: 5, type: 'Achat', quantite: 20, montant: 4.0, date: '2026-12-03', emetteurId: 5, destinataireId: 5),
      TransactionTicket(id: 6, type: 'Utilisation', quantite: 1, montant: 0, date: '2026-12-04', emetteurId: 1, destinataireId: 10, code: 'TKT-D4E5F6', statut: 'En attente'),
    ]);

    // ---- Liste de notes déjà importée (exemple) ----
    listesNotes.add(
      ListeNotesImportee(
        id: 1,
        enseignantId: 7,
        coursId: 1,
        typeEvaluation: 'DS',
        photo: 'photo_notes_ds.jpg',
        dateImport: '2026-12-03',
        statut: 'Vérifiée',
        lignes: [
          LigneImportee(id: 1, nomLu: 'Mohamed Amine', valeurLue: 14.5, etudiantAssocie: 'mohamedamine@example.com', corrige: true),
          LigneImportee(id: 2, nomLu: 'Nourhen Mansouri', valeurLue: 12.0, etudiantAssocie: 'nourhen@example.com'),
          LigneImportee(id: 3, nomLu: 'Mohamed Ali', valeurLue: 10.5, etudiantAssocie: 'mohamedali@example.com'),
        ],
      ),
    );

    // ---- Emploi du temps (exemple : SI2-Gr1, vrai emploi du temps) ----
    emploiDuTemps.addAll([
      CreneauEmploi(id: nextId(), jour: 'Lundi', heureDebut: '08:30', heureFin: '10:00', matiere: 'TP Programation java', salle: 'Labo Telecom2', enseignant: 'Manel Badri'),
      CreneauEmploi(id: nextId(), jour: 'Lundi', heureDebut: '16:50', heureFin: '18:20', matiere: 'Cr Dévelop mobile', salle: 'Amphi', enseignant: 'Chawki Guessmi'),
      CreneauEmploi(id: nextId(), jour: 'Mardi', heureDebut: '15:10', heureFin: '16:40', matiere: 'Cr Programation java', salle: 'Amphi', enseignant: 'Samar Bouazizi'),
      CreneauEmploi(id: nextId(), jour: 'Mercredi', heureDebut: '08:30', heureFin: '10:00', matiere: 'Cr Conception Sy D\u2019inf', salle: 'Amphi', enseignant: 'Hela Ltifi'),
      CreneauEmploi(id: nextId(), jour: 'Jeudi', heureDebut: '10:10', heureFin: '11:40', matiere: 'TP Services des réseaux', salle: 'Info 3', enseignant: 'Hajlawi Wassim'),
      CreneauEmploi(id: nextId(), jour: 'Vendredi', heureDebut: '08:30', heureFin: '10:00', matiere: 'TP Ingén Base Donnees', salle: 'Info 6', enseignant: 'Hanan Omri'),
      CreneauEmploi(id: nextId(), jour: 'Samedi', heureDebut: '11:50', heureFin: '13:20', matiere: 'Cr Services des réseaux', salle: 'Amphi', enseignant: 'Ibtiissem Brahmi'),
    ]);

    // ---- DS / TP / Examens planifiés (vrais TP de décembre) ----
    evaluations.addAll([
      Evaluation(id: nextId(), type: 'DS', matiere: 'Développement mobile', date: '2026-12-02', heureDebut: '12:00', heureFin: '13:00', salle: 'Salle E'),
      Evaluation(id: nextId(), type: 'TP', matiere: 'Services des réseaux', date: '2026-12-10', heureDebut: '10:10', heureFin: '11:40', salle: 'Info 3'),
      Evaluation(id: nextId(), type: 'TP', matiere: 'JEE', date: '2026-12-10', heureDebut: '13:45', heureFin: '14:15', salle: 'Info 2'),
      Evaluation(id: nextId(), type: 'TP', matiere: 'Ingén Base Donnees', date: '2026-12-11', heureDebut: '08:30', heureFin: '09:00', salle: 'Info 6'),
    ]);

    // ---- Annonces ----
    annonces.addAll([
      Annonce(id: nextId(), titre: 'Hackathon Smart Campus', message: 'Samedi 5 décembre : présentation des projets Facna. Bonne chance à toutes les équipes !', date: '2026-12-05'),
      Annonce(id: nextId(), titre: 'TP Services des réseaux', message: 'Jeudi 10 décembre, 10h10, Info 3. Apportez votre PC avec Packet Tracer.', date: '2026-12-05'),
    ]);

  }

  // ------------------------- RECHERCHES -------------------------

  /// Recherche un utilisateur par son adresse Gmail.
  Utilisateur? findByEmail(String email) {
    for (final u in utilisateurs) {
      if (u.email.toLowerCase() == email.toLowerCase()) return u;
    }
    return null;
  }

  /// Recherche un utilisateur par son identifiant QR.
  Utilisateur? findByQR(String qr) {
    for (final u in utilisateurs) {
      if (u.identifiantQR.toLowerCase() == qr.toLowerCase()) return u;
    }
    return null;
  }

  /// Recherche un utilisateur par son identifiant numérique.
  Utilisateur? findById(int id) {
    for (final u in utilisateurs) {
      if (u.id == id) return u;
    }
    return null;
  }

  /// Recherche un cours par son identifiant.
  Cours? coursById(int id) {
    for (final c in cours) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Recherche une séance par son identifiant.
  Seance? seanceById(int id) {
    for (final s in seances) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// Recherche une séance par son code QR.
  Seance? seanceByCode(String code) {
    for (final s in seances) {
      if (s.code == code) return s;
    }
    return null;
  }

  /// Tous les étudiants.
  List<Etudiant> get etudiants => utilisateurs.whereType<Etudiant>().toList();

  /// Tous les enseignants.
  List<Enseignant> get enseignants =>
      utilisateurs.whereType<Enseignant>().toList();

  /// Inscriptions en attente de validation.
  List<Utilisateur> get inscriptionsEnAttente =>
      utilisateurs.where((u) => u.statutValidation == 'En attente').toList();

  /// L'étudiant connecté (ou le premier étudiant si ce n'est pas un étudiant).
  Etudiant get currentEtudiant {
    final u = currentUser;
    if (u is Etudiant) return u;
    return utilisateurs.whereType<Etudiant>().first;
  }

  /// Présences d'une séance.
  List<Presence> presencesOfSeance(int seanceId) {
    return presences.where((p) => p.seanceId == seanceId).toList();
  }

  /// Présences d'un étudiant.
  List<Presence> presencesOfEtudiant(int etudiantId) {
    return presences.where((p) => p.etudiantId == etudiantId).toList();
  }

  /// Transactions d'un étudiant (achats, offres, utilisations).
  List<TransactionTicket> transactionsOfEtudiant(int etudiantId) {
    return transactions
        .where((t) => t.emetteurId == etudiantId || t.destinataireId == etudiantId)
        .toList();
  }

  // ------------------------- PRÉSENCE (UC3 + UC4) -------------------------

  /// Marque la présence d'un étudiant pour une séance.
  /// Retourne 'ok', 'deja', 'expire' ou 'invalide'.
  String marquerPresence(int etudiantId, Seance seance, String code) {
    if (code != seance.code) return 'invalide';
    if (!seance.estValable) return 'expire';
    final deja = presences.any(
          (p) => p.etudiantId == etudiantId && p.seanceId == seance.id,
    );
    if (deja) return 'deja';
    presences.add(
      Presence(
        id: nextId(),
        etudiantId: etudiantId,
        seanceId: seance.id,
        horodatage: DateTime.now(),
        code: code,
      ),
    );
    return 'ok';
  }

  /// Marque la présence à partir du code scanné seulement
  /// (la séance est retrouvée par son code).
  String marquerPresenceParCode(int etudiantId, String code) {
    final seance = seanceByCode(code);
    if (seance == null) return 'invalide';
    return marquerPresence(etudiantId, seance, code);
  }

  // ------------------------- MOYENNES (UC6) -------------------------

  /// Moyenne d'un type d'évaluation (TP, DS ou Examen) pour un cours.
  /// Retourne null si aucune note de ce type n'est publiée.
  double? moyenneType(int etudiantId, int coursId, String type) {
    final list = notes
        .where((n) =>
    n.etudiantId == etudiantId &&
        n.coursId == coursId &&
        n.typeEvaluation == type &&
        n.statut == 'Publiée')
        .toList();
    if (list.isEmpty) return null;
    double somme = 0;
    for (final n in list) {
      somme += n.valeur;
    }
    return somme / list.length;
  }

  /// Moyenne pondérée : TP 20 % + DS 30 % + Examen 50 %.
  /// Si un type manque, la pondération est recalculée sur les types présents.
  double moyennePonderee(int etudiantId, int coursId) {
    final tp = moyenneType(etudiantId, coursId, 'TP');
    final ds = moyenneType(etudiantId, coursId, 'DS');
    final ex = moyenneType(etudiantId, coursId, 'Examen');
    double somme = 0;
    double poids = 0;
    // Pondération officielle FST Sidi Bouzid : Examen 70 %, TP 10 %, DS/TD 20 %.
    // Renormalisation automatique sur les éléments présents.
    if (tp != null) {
      somme += tp * 0.1;
      poids += 0.1;
    }
    if (ds != null) {
      somme += ds * 0.2;
      poids += 0.2;
    }
    if (ex != null) {
      somme += ex * 0.7;
      poids += 0.7;
    }
    if (poids == 0) return 0;
    return somme / poids;
  }

  /// Moyenne générale d'un étudiant sur tous ses cours.
  double moyenneGenerale(int etudiantId) {
    double somme = 0;
    int nb = 0;
    for (final c in cours) {
      final m = moyennePonderee(etudiantId, c.id);
      if (m > 0) {
        somme += m;
        nb++;
      }
    }
    if (nb == 0) return 0;
    return somme / nb;
  }

  // ------------------------- TICKETS FTOURI (UC11 à UC16) -------------------------

  /// UC11 — L'étudiant achète des tickets selon un tarif.
  /// Paiement en espèces au vendeur. Retourne 'ok' ou un message d'erreur.
  String acheterTickets(int etudiantId, Tarif tarif) {
    final etu = findById(etudiantId);
    if (etu == null || etu is! Etudiant) return 'Étudiant introuvable.';
    etu.soldeTickets += tarif.quantite;
    transactions.add(
      TransactionTicket(
        id: nextId(),
        type: 'Achat',
        quantite: tarif.quantite,
        montant: tarif.prix,
        date: formatDate(DateTime.now()),
        emetteurId: etudiantId,
        destinataireId: etudiantId,
      ),
    );
    return 'ok';
  }

  /// UC12 — Le vendeur vend des tickets à un étudiant (espèces).
  String vendreTickets(int vendeurId, int acheteurId, Tarif tarif) {
    final acheteur = findById(acheteurId);
    if (acheteur == null || acheteur is! Etudiant) {
      return 'Acheteur introuvable.';
    }
    acheteur.soldeTickets += tarif.quantite;
    transactions.add(
      TransactionTicket(
        id: nextId(),
        type: 'Vente',
        quantite: tarif.quantite,
        montant: tarif.prix,
        date: formatDate(DateTime.now()),
        emetteurId: vendeurId,
        destinataireId: acheteurId,
      ),
    );
    return 'ok';
  }

  /// UC16 — Offre des tickets à un autre étudiant.
  String offrirTickets(int emetteurId, int destinataireId, int quantite) {
    final emetteur = findById(emetteurId);
    final dest = findById(destinataireId);
    if (emetteur == null || emetteur is! Etudiant) {
      return 'Émetteur introuvable.';
    }
    if (dest == null || dest is! Etudiant) {
      return 'Destinataire introuvable.';
    }
    if (quantite <= 0) return 'Quantité invalide.';
    if (emetteur.soldeTickets < quantite) return 'Solde insuffisant.';
    emetteur.soldeTickets -= quantite;
    dest.soldeTickets += quantite;
    transactions.add(
      TransactionTicket(
        id: nextId(),
        type: 'Offre',
        quantite: quantite,
        montant: 0,
        date: formatDate(DateTime.now()),
        emetteurId: emetteurId,
        destinataireId: destinataireId,
      ),
    );
    return 'ok';
  }

  /// UC14 — L'étudiant utilise 1 ticket au restaurant.
  /// Retourne le code du ticket à présenter à la cantine,
  /// ou un message d'erreur si le solde est insuffisant.
  String utiliserTicket(int etudiantId) {
    final etu = findById(etudiantId);
    if (etu == null || etu is! Etudiant) return 'Étudiant introuvable.';
    if (etu.soldeTickets < 1) {
      return 'Solde insuffisant. Achète des tickets.';
    }
    etu.soldeTickets -= 1;
    final code = generateTicketCode();
    transactions.add(
      TransactionTicket(
        id: nextId(),
        type: 'Utilisation',
        quantite: 1,
        montant: 0,
        date: formatDate(DateTime.now()),
        emetteurId: etudiantId,
        destinataireId: 10,
        code: code,
        statut: 'En attente',
      ),
    );
    return code;
  }

  /// UC15 — La cantine valide le code d'un ticket.
  /// Retourne 'ok' ou un message d'erreur.
  String validerTicketCode(String codeTicket) {
    TransactionTicket? t;
    for (final tr in transactions) {
      if (tr.code == codeTicket && tr.type == 'Utilisation') {
        t = tr;
        break;
      }
    }
    if (t == null) return 'Code introuvable.';
    if (t.statut == 'Validé') return 'Ticket déjà validé.';
    t.statut = 'Validé';
    return 'ok';
  }

  /// Tickets en attente de validation à la cantine.
  List<TransactionTicket> get ticketsEnAttente {
    return transactions
        .where((t) => t.type == 'Utilisation' && t.statut == 'En attente')
        .toList();
  }

  // ------------------------- NOTES OCR (UC7 à UC10) -------------------------

  /// UC7 + UC8 — Crée une liste de notes à partir d'une photo (OCR simulé) :
  /// une ligne par étudiant validé, avec une valeur lue.
  ListeNotesImportee creerListeNotes(int enseignantId, Cours cours) {
    final etudiantsValides =
    utilisateurs.whereType<Etudiant>().where((e) => e.estValide).toList();
    const valeursLues = [14.5, 12.0, 10.5, 9.5, 16.0, 15.5];
    final lignes = <LigneImportee>[];
    for (int i = 0; i < etudiantsValides.length; i++) {
      final e = etudiantsValides[i];
      lignes.add(
        LigneImportee(
          id: nextId(),
          nomLu: e.nom,
          valeurLue: valeursLues[i % valeursLues.length],
          etudiantAssocie: e.email,
        ),
      );
    }
    final liste = ListeNotesImportee(
      id: nextId(),
      enseignantId: enseignantId,
      coursId: cours.id,
      typeEvaluation: 'DS',
      photo: 'photo_notes_${cours.id}.jpg',
      dateImport: formatDate(DateTime.now()),
      lignes: lignes,
    );
    listesNotes.add(liste);
    return liste;
  }

  /// UC9 — Vérifie le tableau et l'envoie à l'administrateur.
  /// Les notes ne sont PAS publiées : l'administrateur les publie
  /// quand le moment est venu (publierListe).
  /// Retourne 'ok:<nombre>' ou un message d'erreur.
  String envoyerMoyennes(ListeNotesImportee liste) {
    if (!liste.valeursValables) {
      return 'Certaines valeurs sont invalides (0 à 20).';
    }
    liste.statut = 'Envoyée';
    return 'ok:${liste.lignes.length}';
  }

  /// Publication par l'administrateur : chaque étudiant reçoit
  /// seulement sa propre note (statut 'Publiée').
  /// Retourne 'ok:<nombre>' ou un message d'erreur.
  String publierListe(ListeNotesImportee liste) {
    if (!liste.valeursValables) {
      return 'Certaines valeurs sont invalides (0 à 20).';
    }
    int publiees = 0;
    for (final ligne in liste.lignes) {
      final etu = findByEmail(ligne.etudiantAssocie);
      if (etu == null) continue;
      Note? existante;
      for (final n in notes) {
        if (n.etudiantId == etu.id &&
            n.coursId == liste.coursId &&
            n.typeEvaluation == liste.typeEvaluation) {
          existante = n;
          break;
        }
      }
      if (existante != null) {
        existante.valeur = ligne.valeurLue;
        existante.statut = 'Publiée';
      } else {
        notes.add(
          Note(
            id: nextId(),
            etudiantId: etu.id,
            coursId: liste.coursId,
            typeEvaluation: liste.typeEvaluation,
            valeur: ligne.valeurLue,
          ),
        );
      }
      publiees++;
    }
    liste.statut = 'Publiée';
    return 'ok:$publiees';
  }

  /// Listes de notes en attente de publication par l'administrateur
  /// (vérifiées par l'enseignant ou envoyées par lui).
  List<ListeNotesImportee> get listesAPublier =>
      listesNotes.where((l) => l.statut == 'Vérifiée' || l.statut == 'Envoyée').toList();

  // ------------------------- COMPTES (UC1, UC17, UC18) -------------------------

  /// Crée un utilisateur du bon type selon le rôle choisi.
  Utilisateur creerUtilisateurPourRole({
    required String nom,
    required String email,
    required String role,
    required String identifiantQR,
    String statutValidation = 'En attente',
    String photoCarte = '',
    String numeroInscription = '',
    String niveau = '',
    int soldeTickets = 0,
  }) {
    final id = nextId();
    switch (role) {
      case 'Enseignant':
        return Enseignant(
          id: id,
          nom: nom,
          email: email,
          identifiantQR: identifiantQR,
          statutValidation: statutValidation,
          photoCarte: photoCarte,
          numeroInscription: numeroInscription,
          niveau: niveau,
        );
      case 'Vendeur':
        return Vendeur(
          id: id,
          nom: nom,
          email: email,
          identifiantQR: identifiantQR,
          statutValidation: statutValidation,
          photoCarte: photoCarte,
          numeroInscription: numeroInscription,
          niveau: niveau,
        );
      case 'Cantine':
        return Cantine(
          id: id,
          nom: nom,
          email: email,
          identifiantQR: identifiantQR,
          statutValidation: statutValidation,
          photoCarte: photoCarte,
          numeroInscription: numeroInscription,
          niveau: niveau,
        );
      case 'Administrateur':
        return Administrateur(
          id: id,
          nom: nom,
          email: email,
          identifiantQR: identifiantQR,
          statutValidation: statutValidation,
          photoCarte: photoCarte,
          numeroInscription: numeroInscription,
          niveau: niveau,
        );
      default:
        return Etudiant(
          id: id,
          nom: nom,
          email: email,
          identifiantQR: identifiantQR,
          statutValidation: statutValidation,
          photoCarte: photoCarte,
          numeroInscription: numeroInscription,
          niveau: niveau,
          soldeTickets: soldeTickets,
        );
    }
  }

  /// Démarre une nouvelle séance pour un cours (l'enseignant).
  Seance demarrerSeance(Cours cours, String salle) {
    final maintenant = DateTime.now();
    final seance = Seance(
      id: nextId(),
      coursId: cours.id,
      date: formatDate(maintenant),
      salle: salle,
      jour: 'Samedi',
      heureDebut: formatHeure(maintenant),
      heureFin: formatHeure(maintenant.add(const Duration(hours: 1, minutes: 30))),
      dateExpiration: maintenant.add(const Duration(hours: 2)),
      code: generateCode(),
      active: true,
    );
    seances.add(seance);
    currentSessionCode = seance.code;
    currentSeanceId = seance.id;
    return seance;
  }

  /// Statistiques globales pour l'administrateur.
  Map<String, int> statistiques() {
    return {
      'utilisateurs': utilisateurs.length,
      'etudiants': etudiants.length,
      'enAttente': inscriptionsEnAttente.length,
      'cours': cours.length,
      'seances': seances.length,
      'presences': presences.length,
      'transactions': transactions.length,
    };
  }
}

// ============================================================================
//  APPLICATION
// ============================================================================
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2200), () {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBlue,
      body: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: const Duration(milliseconds: 1200),
          builder: (context, value, child) {
            return Opacity(
              opacity: value,
              child: Transform.scale(
                scale: 0.8 + 0.2 * value,
                child: child,
              ),
            );
          },
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Facna',
                style: TextStyle(
                  fontSize: 64,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Smart Campus — FST Sidi Bouzid',
                style: TextStyle(fontSize: 16, color: Colors.white70),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
class FacnaApp extends StatelessWidget {
  const FacnaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Facna',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: kBlue),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: kBlue,
          foregroundColor: Colors.white,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: kBlue,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

/// Page d'accueil selon le rôle de l'utilisateur connecté.
Widget pageAccueilPourRole(String role) {
  switch (role) {
    case 'Enseignant':
      return const TeacherHomePage();
    case 'Vendeur':
      return const SellerHomePage();
    case 'Cantine':
      return const CanteenHomePage();
    case 'Administrateur':
      return const AdminHomePage();
    default:
      return const StudentHomePage();
  }
}

/// Déconnexion : retour à l'écran de connexion.
void seDeconnecter(BuildContext context) {
  AppData().currentUser = null;
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (context) => const LoginScreen()),
        (_) => false,
  );
}

// ============================================================================
//  CONNEXION / INSCRIPTION — UC2 + UC1 (AnimatedLogin, GitHub)
// ============================================================================
PageRouteBuilder _peelRoute(Widget page) {
  return PageRouteBuilder(
    transitionDuration: const Duration(milliseconds: 600),
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved =
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.25, 1.0),
          end: Offset.zero,
        ).animate(curved),
        child: RotationTransition(
          turns: Tween<double>(begin: 0.06, end: 0.0).animate(curved),
          alignment: Alignment.bottomRight,
          child: ClipRRect(
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(28 * (1 - curved.value)),
            ),
            child: child,
          ),
        ),
      );
    },
  );
}
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  Future<String?> _onLogin(LoginData data) async {
    final user = AppData().findByEmail(data.email);
    if (user == null) {
      return 'Aucun compte associé à cette adresse Gmail. Créez un compte.';
    }
    if (!user.estValide) {
      return 'Votre inscription est en attente de validation par l’administrateur.';
    }
    AppData().currentUser = user;
    if (!mounted) return null;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => pageAccueilPourRole(user.role)),
    );
    return null;
  }

  Future<String?> _onSignup(SignUpData data) async {
    if (AppData().findByEmail(data.email) != null) {
      return 'Cette adresse possède déjà un compte.';
    }
    final user = AppData().creerUtilisateurPourRole(
      nom: data.name,
      email: data.email,
      role: 'Étudiant',
      identifiantQR: generateUserQr('ETU'),
    );
    AppData().utilisateurs.add(user);
    AppData().currentUser = user;
    if (!mounted) return null;
    Navigator.pushReplacement(
      context,
      _peelRoute(const RoleScreen()),
    );
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedLogin(
      onLogin: _onLogin,
      onSignup: _onSignup,
      onForgotPassword: (_) async =>
      'La réinitialisation n’est pas disponible pour le moment.',
      logo: const Text(
        'Facna',
        style: TextStyle(
          fontSize: 36,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
      signUpMode: SignUpModes.both,
      showForgotPassword: false,
      loginMobileTheme: LoginViewTheme(
        backgroundColor: kBlue,
        formFieldBackgroundColor: Colors.white,
        formWidthRatio: 80,
      ),
      loginDesktopTheme: LoginViewTheme(
        backgroundColor: kBlue,
        formFieldBackgroundColor: Colors.white,
        formWidthRatio: 60,
      ),
      loginTexts: LoginTexts(
        welcome: 'Bienvenue sur Facna',
        welcomeDescription:
        'Smart Campus - FST Sidi Bouzid. Créez votre compte universitaire.',
        welcomeBack: 'Bon retour !',
        welcomeBackDescription:
        'Connectez-vous à votre espace universitaire.',
        login: 'Se connecter',
        signUp: 'S’inscrire',
        loginFormTitle: 'Connexion',
        signUpFormTitle: 'Inscription',
        loginUseEmail: 'Se connecter avec Gmail',
        signUpUseEmail: 'S’inscrire avec Gmail',
        forgotPassword: 'Mot de passe oublié ?',
        notHaveAnAccount: 'Pas encore de compte ?',
        alreadyHaveAnAccount: 'Déjà un compte ?',
        nameHint: 'Nom complet',
        confirmPasswordHint: 'Confirmer le mot de passe',
        passwordMatchingError: 'Les mots de passe ne correspondent pas.',
        dialogButtonText: 'OK',
      ),
    );
  }
}

// ============================================================================
//  INSCRIPTION (SUITE) — UC1 : choix du rôle + photo de carte lue par l'IA
// ============================================================================
/// Écran de vérification du visage, style Face ID :
/// une seule session caméra avec un cercle, l'utilisateur tourne
/// la tête (à gauche / à droite) et cligne des yeux. La photo
/// capturée est renvoyée à l'écran d'inscription.
class FaceCaptureScreen extends StatelessWidget {
  const FaceCaptureScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Vérification du visage')),
      body: FaceCaptureView(
        theme: FaceCaptureTheme(
          primary: kBlue,
          background: Colors.black,
          textPrimary: Colors.white,
        ),
        config: FaceCaptureConfig(
          faceCircleSize: 280,
          // La version 1.0.3 du paquet ne gère pas les étapes
          // turnLeft/turnRight (elles ne se terminent jamais) :
          // on garde seulement blink et smile, qui fonctionnent.
          livenessSteps: [
            LivenessType.blink,
            LivenessType.smile,
          ],
        ),
        onCompleted: (result) {
          Navigator.pop(context, result.imagePath);
        },
      ),
    );
  }
}

class RoleScreen extends StatefulWidget {
  const RoleScreen({super.key});

  @override
  State<RoleScreen> createState() => _RoleScreenState();
}

class _RoleScreenState extends State<RoleScreen> {
  String _role = 'Étudiant';
  File? _cardImage;
  bool _photoAdded = false;
  bool _reading = false;
  String _aiMessage = '';
  // Vérification du visage (style Face ID) : une seule photo capturée
  // pendant une session guidée (tête à gauche / droite + clignement).
  File? _facePhoto;
  bool _verifyingFace = false;
  String _faceMessage = '';
  double? _matchScore;
  final List<String> _roles = [
    'Étudiant',
    'Enseignant',
    'Vendeur',
    'Cantine',
    'Administrateur',
  ];
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _idController = TextEditingController();
  final TextEditingController _facultyController = TextEditingController();
  final TextEditingController _levelController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final user = AppData().currentUser;
    if (user != null) {
      _nameController.text = user.nom;
      _facultyController.text = user.faculte;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _idController.dispose();
    _facultyController.dispose();
    _levelController.dispose();
    super.dispose();
  }

  String _prefixForRole(String role) {
    switch (role) {
      case 'Enseignant':
        return 'ENS';
      case 'Vendeur':
        return 'VEN';
      case 'Cantine':
        return 'CAN';
      case 'Administrateur':
        return 'ADM';
      default:
        return 'ETU';
    }
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final XFile? photo = await ImagePicker().pickImage(source: source);
      if (photo == null) return;
      setState(() {
        _cardImage = File(photo.path);
        _photoAdded = true;
        _aiMessage = '';
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Photo impossible : $e')),
      );
    }
  }

  /// Envoie la photo de la carte à Gemini, qui extrait les informations.
  Future<void> _readWithAI() async {
    final image = _cardImage;
    if (image == null) return;
    final apiKey = dotenv.env['GEMINI_API_KEY'] ?? '';
    if (apiKey.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Clé API manquante. Ajoutez GEMINI_API_KEY dans le fichier .env',
          ),
        ),
      );
      return;
    }
    setState(() {
      _reading = true;
      _aiMessage = 'Lecture de la carte par l’IA…';
    });
    try {
      final bytes = await image.readAsBytes();
      final base64Image = base64Encode(bytes);
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash:generateContent?key=$apiKey',
      );
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {
                  'text':
                  'Lis cette carte d’étudiant tunisienne et extrais : nom complet, numéro d’inscription (matricule), faculté, niveau ou année d’étude. Réponds uniquement en JSON, sans autre texte : {"nom": "...", "numero": "...", "faculte": "...", "niveau": "..."}. Si un champ est illisible, mets une chaîne vide.',
                },
                {
                  'inline_data': {
                    'mime_type': 'image/jpeg',
                    'data': base64Image,
                  },
                },
              ],
            },
          ],
        }),
      );
      if (response.statusCode != 200) {
        throw Exception('Gemini a répondu ${response.statusCode}');
      }
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      String text =
      data['candidates'][0]['content']['parts'][0]['text'] as String;
      text = text.replaceAll('```json', '').replaceAll('```', '').trim();
      final info = jsonDecode(text) as Map<String, dynamic>;
      setState(() {
        _nameController.text = (info['nom'] ?? '').toString();
        _idController.text = (info['numero'] ?? '').toString();
        _facultyController.text = (info['faculte'] ?? '').toString();
        _levelController.text = (info['niveau'] ?? '').toString();
        _aiMessage =
        'Informations lues par l’IA. Vérifiez-les avant de terminer.';
      });
    } catch (e) {
      setState(() => _aiMessage = 'Lecture IA impossible : $e');
    } finally {
      setState(() => _reading = false);
    }
  }

  /// Ouvre l'écran de capture du visage (style Face ID) et garde
  /// la photo capturée pour la comparaison avec la carte.
  Future<void> _captureFaceID() async {
    final String? path = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (context) => const FaceCaptureScreen()),
    );
    if (path == null) return;
    setState(() {
      _facePhoto = File(path);
      _faceMessage = '';
      _matchScore = null;
    });
  }

  /// Compare la photo du visage (de face) avec la photo de la carte
  /// grâce à Gemini : la même personne ou non, avec un score /100.
  Future<void> _verifyFaceWithAI() async {
    final face = _facePhoto;
    final carte = _cardImage;
    if (face == null || carte == null) return;
    final apiKey = dotenv.env['GEMINI_API_KEY'] ?? '';
    if (apiKey.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Clé API manquante. Ajoutez GEMINI_API_KEY dans le fichier .env',
          ),
        ),
      );
      return;
    }
    setState(() {
      _verifyingFace = true;
      _faceMessage = 'Comparaison du visage avec la carte…';
    });
    try {
      final faceBytes = await face.readAsBytes();
      final carteBytes = await carte.readAsBytes();
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash:generateContent?key=$apiKey',
      );
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {
                  'text':
                  'Voici deux photos : la première est un visage (selfie), la deuxième est une carte d’étudiant ou d’identité. Dis-moi si les deux photos montrent la même personne. Réponds uniquement en JSON, sans autre texte : {"meme_personne": true, "score": 87, "remarque": "..."}. Le score va de 0 à 100.',
                },
                {
                  'inline_data': {
                    'mime_type': 'image/jpeg',
                    'data': base64Encode(faceBytes),
                  },
                },
                {
                  'inline_data': {
                    'mime_type': 'image/jpeg',
                    'data': base64Encode(carteBytes),
                  },
                },
              ],
            },
          ],
        }),
      );
      if (response.statusCode != 200) {
        throw Exception('Gemini a répondu ${response.statusCode}');
      }
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      String text =
      data['candidates'][0]['content']['parts'][0]['text'] as String;
      text = text.replaceAll('```json', '').replaceAll('```', '').trim();
      final info = jsonDecode(text) as Map<String, dynamic>;
      final score = (info['score'] as num?)?.toDouble() ?? 0;
      final meme = info['meme_personne'] == true;
      setState(() {
        _matchScore = score;
        _faceMessage = meme
            ? 'Visage compatible avec la carte : ${score.toStringAsFixed(0)} / 100.'
            : 'Attention : le visage ne semble pas correspondre à la carte (${score.toStringAsFixed(0)} / 100). Vérifiez les photos.';
      });
    } catch (e) {
      setState(() => _faceMessage = 'Comparaison IA impossible : $e');
    } finally {
      setState(() => _verifyingFace = false);
    }
  }

  void _finish() {
    final data = AppData();
    final ancien = data.currentUser;
    if (ancien == null) return;
    if (!_photoAdded) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _role == 'Étudiant'
                ? 'Ajoutez une photo de votre carte d’étudiant.'
                : 'Ajoutez une photo de votre carte d’identité.',
          ),
        ),
      );
      return;
    }
    if (_facePhoto == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Vérifiez votre visage (Face ID) avant de terminer.',
          ),
        ),
      );
      return;
    }
    // Le rôle est fixé par la sous-classe : on remplace l'utilisateur
    // par un objet du bon type (Étudiant, Enseignant, ...).
    final nouveau = data.creerUtilisateurPourRole(
      nom: _nameController.text.trim().isEmpty
          ? ancien.nom
          : _nameController.text.trim(),
      email: ancien.email,
      role: _role,
      identifiantQR: generateUserQr(_prefixForRole(_role)),
      statutValidation: 'Validé',
      photoCarte: 'carte_${DateTime.now().millisecondsSinceEpoch}.jpg',
      numeroInscription: _idController.text.trim(),
      niveau: _levelController.text.trim(),
      soldeTickets: ancien is Etudiant ? ancien.soldeTickets : 0,
    );
    // Vérification du visage (style Face ID) : la photo capturée + le score IA.
    nouveau.photosVisage = {'face': _facePhoto!.path};
    nouveau.visageVerifie = true;
    nouveau.scoreCorrespondance = _matchScore ?? 0;
    data.utilisateurs.remove(ancien);
    data.utilisateurs.add(nouveau);
    data.currentUser = nouveau;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => pageAccueilPourRole(nouveau.role),
      ),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Inscription terminée. Bienvenue !'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Compléter l’inscription')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Choisissez votre rôle',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: _roles.map((r) {
                return ChoiceChip(
                  label: Text(r),
                  selected: _role == r,
                  onSelected: (_) => setState(() => _role = r),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            Text(
              _role == 'Étudiant'
                  ? 'Photo de la carte d’étudiant'
                  : 'Photo de la carte d’identité',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickPhoto(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera),
                    label: const Text('Appareil photo'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickPhoto(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Galerie'),
                  ),
                ),
              ],
            ),
            if (_cardImage != null) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(_cardImage!, height: 200, fit: BoxFit.cover),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _reading ? null : _readWithAI,
                icon: const Icon(Icons.auto_awesome),
                label: Text(
                  _reading ? 'Lecture en cours…' : 'Lire les informations (IA)',
                ),
              ),
            ],
            if (_aiMessage.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(_aiMessage, style: const TextStyle(color: Colors.grey)),
            ],
            const SizedBox(height: 24),
            const Text(
              'Vérification du visage (Face ID)',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Placez votre visage dans le cercle, clignez des yeux puis souriez. La photo sera comparée à celle de votre carte.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _captureFaceID,
              icon: const Icon(Icons.face),
              label: Text(
                _facePhoto == null
                    ? 'Vérifier mon visage (Face ID)'
                    : 'Refaire la vérification du visage',
              ),
            ),
            if (_facePhoto != null) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(_facePhoto!, height: 160, fit: BoxFit.cover),
              ),
            ],
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: (_facePhoto != null &&
                  _cardImage != null &&
                  !_verifyingFace)
                  ? _verifyFaceWithAI
                  : null,
              icon: const Icon(Icons.compare_arrows),
              label: Text(
                _verifyingFace
                    ? 'Comparaison en cours…'
                    : 'Comparer avec la carte (IA)',
              ),
            ),
            if (_faceMessage.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                _faceMessage,
                style: TextStyle(
                  color: (_matchScore ?? 0) >= 70
                      ? Colors.green
                      : Colors.orange,
                ),
              ),
            ],
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nom complet',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _idController,
              decoration: const InputDecoration(
                labelText: 'N° d’inscription (matricule)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _facultyController,
              decoration: const InputDecoration(
                labelText: 'Faculté',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _levelController,
              decoration: const InputDecoration(
                labelText: 'Niveau / Année',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(onPressed: _finish, child: const Text('Terminer')),
            const SizedBox(height: 16),
            const Text(
              'Votre inscription sera validée par l’administration.',
              style: TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- Page d'attente de validation (UC1 / UC17) ----------
class PendingValidationPage extends StatelessWidget {
  const PendingValidationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = AppData().currentUser;
    return Scaffold(
      appBar: AppBar(title: const Text('Inscription envoyée')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.hourglass_top, size: 72, color: kBlue),
            const SizedBox(height: 24),
            const Text(
              'Inscription en attente de validation',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              'Merci ${user?.nom ?? ''}. Votre demande (${user?.role ?? ''}) '
                  'sera validée par l’administration de la FST Sidi Bouzid. '
                  'Vous pourrez ensuite vous connecter avec votre Gmail.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Nom : ${user?.nom ?? ''}'),
                    const SizedBox(height: 4),
                    Text('Gmail : ${user?.email ?? ''}'),
                    const SizedBox(height: 4),
                    Text('Rôle : ${user?.role ?? ''}'),
                    const SizedBox(height: 4),
                    Text('QR : ${user?.identifiantQR ?? ''}'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const LoginScreen(),
                  ),
                      (_) => false,
                );
              },
              child: const Text('Retour à la connexion'),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
//  PROFIL — QR personnel, informations, déconnexion
// ============================================================================
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = AppData().currentUser;
    final data = AppData();
    final isStudent = user is Etudiant;
    return Scaffold(
      appBar: AppBar(title: const Text('Mon profil')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              color: kBlueLight,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user?.nom ?? '',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text('Gmail : ${user?.email ?? ''}'),
                    const SizedBox(height: 4),
                    Text('Rôle : ${user?.role ?? ''}'),
                    const SizedBox(height: 4),
                    Text('Statut : ${user?.statutValidation ?? ''}'),
                    if (user != null && user.numeroInscription.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text('N° inscription : ${user.numeroInscription}'),
                    ],
                    const SizedBox(height: 4),
                    Text('Faculté : ${user?.faculte ?? ''}'),
                    if (user != null && user.niveau.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text('Niveau : ${user.niveau}'),
                    ],
                    if (isStudent) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Solde : ${(user as Etudiant).soldeTickets} tickets',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: kBlue,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Mon QR personnel',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Présentez ce QR au vendeur ou à la cantine.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            Center(
              child: Container(
                padding: const EdgeInsets.all(16),
                color: Colors.white,
                child: QrImageView(
                  data: user?.identifiantQR ?? '',
                  version: QrVersions.auto,
                  size: 220,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              user?.identifiantQR ?? '',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            if (isStudent)
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const TransactionsPage(),
                    ),
                  );
                },
                icon: const Icon(Icons.receipt_long),
                label: const Text('Historique de mes tickets'),
              ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ChatPage()),
                );
              },
              icon: const Icon(Icons.chat),
              label: const Text('Chatbot Facna'),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () => seDeconnecter(context),
              icon: const Icon(Icons.logout),
              label: const Text('Se déconnecter'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            ),
            const SizedBox(height: 16),
            Text(
              'Facna — Smart Campus — FST Sidi Bouzid\n'
                  '${data.utilisateurs.length} comptes — ${data.cours.length} cours — '
                  '${data.seances.length} séances',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
//  ACCUEIL ÉTUDIANT — UC3, UC6, UC11, UC14, UC16
//  Navigation en bas : Accueil / Présence / Ftouri / Notes
// ============================================================================
class StudentHomePage extends StatefulWidget {
  const StudentHomePage({super.key});

  @override
  State<StudentHomePage> createState() => _StudentHomePageState();
}

class _StudentHomePageState extends State<StudentHomePage> {
  int _index = 0;

  final List<Widget> _pages = const [
    StudentHomeTab(),
    StudentPresenceTab(),
    StudentTicketsTab(),
    StudentGradesTab(),
    StudentCalendrierTab(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_index],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: kBlue,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Accueil'),
          BottomNavigationBarItem(icon: Icon(Icons.qr_code), label: 'Présence'),
          BottomNavigationBarItem(icon: Icon(Icons.restaurant), label: 'Ftouri'),
          BottomNavigationBarItem(icon: Icon(Icons.school), label: 'Notes'),
          BottomNavigationBarItem(icon: Icon(Icons.calendar_month), label: 'Calendrier'),
        ],
      ),
    );
  }
}

// ---------- Onglet Accueil (étudiant) ----------
class StudentHomeTab extends StatelessWidget {
  const StudentHomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    final data = AppData();
    final etu = data.currentEtudiant;
    final moyenne = etu.moyenneGenerale();
    final presences = data.presencesOfEtudiant(etu.id);
    final prochaines = data.seances.where((s) => s.active).toList();
    final prochainesAujourdhui =
    prochaines.isEmpty ? null : prochaines.first;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Facna'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ProfilePage(),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Bonjour, ${etu.nom}',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              '${etu.niveau} — ${etu.faculte}',
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            ...data.annonces.take(2).map(
                  (a) => Card(
                    color: Colors.blue[50],
                    child: ListTile(
                      leading: const Icon(Icons.campaign, color: kBlue),
                      title: Text(a.titre),
                      subtitle: Text(a.message),
                    ),
                  ),
                ),
            Row(
              children: [
                Expanded(
                  child: _infoCard(
                    'Solde Ftouri',
                    '${etu.soldeTickets} tickets',
                    Icons.restaurant,
                    kTeal,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _infoCard(
                    'Moyenne générale',
                    moyenne > 0 ? moyenne.toStringAsFixed(2) : '—',
                    Icons.school,
                    kBlue,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _infoCard(
                    'Présences',
                    '${presences.length} séance(s)',
                    Icons.check_circle,
                    Colors.green,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _infoCard(
                    'N° inscription',
                    etu.numeroInscription.isEmpty
                        ? '—'
                        : etu.numeroInscription,
                    Icons.badge,
                    kGold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            if (prochainesAujourdhui != null) ...[
              const Text(
                'Prochaine séance',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Card(
                color: kBlueLight,
                child: ListTile(
                  leading: const Icon(Icons.schedule, color: kBlue),
                  title: Text(prochainesAujourdhui.matiere()),
                  subtitle: Text(
                    '${prochainesAujourdhui.jour} ${prochainesAujourdhui.date} — '
                        '${prochainesAujourdhui.heureDebut} à ${prochainesAujourdhui.heureFin} — '
                        'Salle ${prochainesAujourdhui.salle}',
                  ),
                  trailing: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const QrScannerPage(),
                        ),
                      );
                    },
                    child: const Text('Scanner'),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
            const Text(
              'Actions rapides',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _actionButton(
              context,
              'Scanner le QR de présence',
              Icons.qr_code_scanner,
              const QrScannerPage(),
            ),
            const SizedBox(height: 12),
            _actionButton(
              context,
              'Mes tickets Ftouri',
              Icons.restaurant,
              const StudentTicketsTab(),
            ),
            const SizedBox(height: 12),
            _actionButton(
              context,
              'Mes notes et moyennes',
              Icons.school,
              const StudentGradesTab(),
            ),
            const SizedBox(height: 12),
            _actionButton(
              context,
              'Chatbot Facna',
              Icons.chat,
              const ChatPage(),
            ),
            const SizedBox(height: 12),
            _actionButton(
              context,
              'Mon profil et mon QR',
              Icons.person,
              const ProfilePage(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoCard(
      String titre,
      String valeur,
      IconData icone,
      Color couleur,
      ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icone, color: couleur),
            const SizedBox(height: 8),
            Text(
              titre,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 4),
            Text(
              valeur,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionButton(
      BuildContext context,
      String label,
      IconData icone,
      Widget page,
      ) {
    return ElevatedButton.icon(
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => page),
        );
      },
      icon: Icon(icone),
      label: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(label),
      ),
    );
  }
}

// ---------- Onglet Présence (étudiant) — UC3 + UC4 ----------
class StudentPresenceTab extends StatefulWidget {
  const StudentPresenceTab({super.key});

  @override
  State<StudentPresenceTab> createState() => _StudentPresenceTabState();
}

class _StudentPresenceTabState extends State<StudentPresenceTab> {
  @override
  Widget build(BuildContext context) {
    final data = AppData();
    final etu = data.currentEtudiant;
    final mesPresences = data.presencesOfEtudiant(etu.id);
    final seancesTriees = List<Seance>.from(data.seances)
      ..sort((a, b) => b.date.compareTo(a.date));
    return Scaffold(
      appBar: AppBar(title: const Text('Présence')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              color: kTealLight,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.qr_code_scanner, color: kTeal, size: 36),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Scannez le QR affiché en classe. '
                            'Le code change toutes les 60 secondes.',
                        style: TextStyle(fontSize: 14),
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const QrScannerPage(),
                          ),
                        );
                        setState(() {});
                      },
                      child: const Text('Scanner'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Mes présences (${mesPresences.length})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: seancesTriees.isEmpty
                  ? const Center(child: Text('Aucune séance.'))
                  : ListView.builder(
                itemCount: seancesTriees.length,
                itemBuilder: (context, index) {
                  final seance = seancesTriees[index];
                  final present = mesPresences.any(
                        (p) => p.seanceId == seance.id,
                  );
                  final presence = present
                      ? mesPresences.firstWhere(
                        (p) => p.seanceId == seance.id,
                  )
                      : null;
                  return Card(
                    child: ListTile(
                      leading: Icon(
                        present
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        color: present ? Colors.green : Colors.grey,
                      ),
                      title: Text(seance.matiere()),
                      subtitle: Text(
                        '${seance.jour} ${seance.date} — '
                            '${seance.heureDebut} à ${seance.heureFin} — '
                            'Salle ${seance.salle}',
                      ),
                      trailing: present && presence != null
                          ? Text(
                        formatHeure(presence.horodatage),
                        style: const TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      )
                          : const Text(
                        'Absent',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- Onglet Ftouri (étudiant) — UC11, UC14, UC16 ----------
class StudentTicketsTab extends StatefulWidget {
  const StudentTicketsTab({super.key});

  @override
  State<StudentTicketsTab> createState() => _StudentTicketsTabState();
}

class _StudentTicketsTabState extends State<StudentTicketsTab> {
  final TextEditingController _amiController = TextEditingController();
  final TextEditingController _quantiteController = TextEditingController();
  String _categorieAchat = 'Étudiant';

  @override
  void dispose() {
    _amiController.dispose();
    _quantiteController.dispose();
    super.dispose();
  }

  Future<void> _acheter(Tarif tarif) async {
    final code = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (context) => const SellerQrScanPage()),
    );
    if (code == null || code.isEmpty) return;
    final data = AppData();
    final etu = data.currentEtudiant;
    final resultat = data.acheterParQrVendeur(code, etu, tarif);
    if (resultat == 'ok') {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${tarif.quantite} tickets achetés pour ${formatPrix(tarif.prix)} (espèces). '
                'Nouveau solde : ${etu.soldeTickets} tickets.',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(resultat)),
      );
    }
  }

  void _offrir() {
    final ami = _amiController.text.trim();
    final q = int.tryParse(_quantiteController.text.trim()) ?? 0;
    if (ami.isEmpty || q <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Écris l’email ou le QR de l’ami et la quantité.')),
      );
      return;
    }
    final data = AppData();
    final etu = data.currentEtudiant;
    final dest = data.findByEmail(ami) ?? data.findByQR(ami);
    if (dest == null || dest is! Etudiant) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ami introuvable. Vérifie son email ou son QR.')),
      );
      return;
    }
    final resultat = etu.offrirTickets(dest, q);
    if (resultat == 'ok') {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$q tickets offerts à ${dest.nom}.')),
      );
      _amiController.clear();
      _quantiteController.clear();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(resultat)),
      );
    }
  }

  void _utiliser() {
    final data = AppData();
    final etu = data.currentEtudiant;
    final resultat = etu.utiliserTicket();
    if (resultat.startsWith('TKT-')) {
      setState(() {});
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Ticket généré'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Présentez ce code à la cantine :'),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                color: Colors.white,
                child: QrImageView(
                  data: resultat,
                  version: QrVersions.auto,
                  size: 180,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                resultat,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(resultat)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = AppData();
    final etu = data.currentEtudiant;
    final tarifsFiltres =
    data.tarifs.where((t) => t.categorie == _categorieAchat).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Ftouri — Mes tickets')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              color: kTealLight,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.restaurant, color: kTeal, size: 36),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Solde actuel',
                            style: TextStyle(color: Colors.grey)),
                        Text(
                          '${etu.soldeTickets} tickets',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Text('1 ticket = 1 repas',
                            style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Acheter des tickets',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Payez en espèces au vendeur (agent de l’administration), puis '
                  'scannez son QR : 5 tickets = 1 DT (étudiant), 5 tickets = 2 DT '
                  '(personnel). Le QR du vendeur change toutes les 30 secondes.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'Étudiant', label: Text('Étudiant')),
                ButtonSegment(value: 'Personnel', label: Text('Personnel')),
              ],
              selected: {_categorieAchat},
              onSelectionChanged: (s) =>
                  setState(() => _categorieAchat = s.first),
            ),
            const SizedBox(height: 12),
            ...tarifsFiltres.map(
                  (t) => Card(
                child: ListTile(
                  title: Text(t.libelle()),
                  subtitle: Text(
                    'Soit ${t.prixUnitaire.toStringAsFixed(2)} DT par ticket',
                  ),
                  trailing: ElevatedButton(
                    onPressed: () => _acheter(t),
                    child: const Text('Scanner le QR'),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Offrir des tickets à un ami',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _amiController,
              decoration: const InputDecoration(
                labelText: 'Email ou QR de l’ami',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _quantiteController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Quantité',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            ElevatedButton(onPressed: _offrir, child: const Text('Offrir')),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _utiliser,
              icon: const Icon(Icons.restaurant),
              label: const Text('Utiliser 1 ticket au restaurant'),
              style: ElevatedButton.styleFrom(backgroundColor: kTeal),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const TransactionsPage(),
                  ),
                );
              },
              icon: const Icon(Icons.receipt_long),
              label: const Text('Historique de mes tickets'),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- Scanner le QR du vendeur (achat de tickets) ----------
class SellerQrScanPage extends StatefulWidget {
  const SellerQrScanPage({super.key});

  @override
  State<SellerQrScanPage> createState() => _SellerQrScanPageState();
}

class _SellerQrScanPageState extends State<SellerQrScanPage> {
  bool _done = false;
  final TextEditingController _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _choisir(String code) {
    if (_done || code.isEmpty) return;
    setState(() => _done = true);
    Navigator.pop(context, code);
  }

  void _onDetect(BarcodeCapture capture) {
    if (_done || capture.barcodes.isEmpty) return;
    final code = capture.barcodes.first.rawValue;
    if (code == null || code.isEmpty) return;
    _choisir(code);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scanner le QR du vendeur')),
      body: Column(
        children: [
          Expanded(
            flex: 3,
            child: MobileScanner(onDetect: _onDetect),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const Text(
                  'Payez en espèces, puis scannez le QR du vendeur',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _codeController,
                        decoration: const InputDecoration(
                          labelText: 'ou saisir le code du QR',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () => _choisir(_codeController.text.trim()),
                      child: const Text('Valider'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------- Historique des transactions de tickets ----------
class TransactionsPage extends StatelessWidget {
  const TransactionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final data = AppData();
    final etu = data.currentEtudiant;
    final list = data.transactionsOfEtudiant(etu.id).reversed.toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Historique de mes tickets')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Solde : ${etu.soldeTickets} tickets',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: list.isEmpty
                  ? const Center(child: Text('Aucune transaction.'))
                  : ListView.builder(
                itemCount: list.length,
                itemBuilder: (context, index) {
                  final t = list[index];
                  final icon = t.type == 'Achat'
                      ? Icons.shopping_cart
                      : t.type == 'Vente'
                      ? Icons.store
                      : t.type == 'Offre'
                      ? Icons.card_giftcard
                      : Icons.restaurant;
                  return Card(
                    child: ListTile(
                      leading: Icon(icon, color: kBlue),
                      title: Text(t.libelle()),
                      subtitle: Text(
                        '${t.date} — ${t.nomEmetteur()} → ${t.nomDestinataire()}'
                            '${t.code.isNotEmpty ? ' — ${t.code}' : ''}',
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (t.montant > 0)
                            Text(formatPrix(t.montant)),
                          Text(
                            t.statut,
                            style: TextStyle(
                              color: t.statut == 'Validé'
                                  ? Colors.green
                                  : Colors.orange,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- Onglet Notes (étudiant) — UC6 ----------
// L'étudiant voit seulement ses propres moyennes, jamais celles des autres.
class StudentGradesTab extends StatelessWidget {
  const StudentGradesTab({super.key});

  @override
  Widget build(BuildContext context) {
    final data = AppData();
    final etu = data.currentEtudiant;
    final moyenneGenerale = etu.moyenneGenerale();
    return Scaffold(
      appBar: AppBar(title: const Text('Mes notes')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              color: kBlueLight,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.school, color: kBlue, size: 36),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Moyenne générale',
                            style: TextStyle(color: Colors.grey)),
                        Text(
                          moyenneGenerale > 0
                              ? moyenneGenerale.toStringAsFixed(2)
                              : '—',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: couleurMoyenne(moyenneGenerale),
                          ),
                        ),
                        Text(
                          appreciationMoyenne(moyenneGenerale),
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Pondération : TP 20 % + DS 30 % + Examen 50 %.',
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                itemCount: data.cours.length,
                itemBuilder: (context, index) {
                  final cours = data.cours[index];
                  final moyenne = etu.consulterMoyenne(cours.id);
                  final tp = data.moyenneType(etu.id, cours.id, 'TP');
                  final ds = data.moyenneType(etu.id, cours.id, 'DS');
                  final ex = data.moyenneType(etu.id, cours.id, 'Examen');
                  final aDesNotes = tp != null || ds != null || ex != null;
                  return Card(
                    child: InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                CourseGradesDetailPage(cours: cours),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    cours.matiere,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                Text(
                                  aDesNotes
                                      ? formatMoyenne(moyenne)
                                      : '—',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: aDesNotes
                                        ? couleurMoyenne(moyenne)
                                        : Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            if (aDesNotes)
                              LinearProgressIndicator(
                                value: moyenne / 20,
                                backgroundColor: Colors.grey[300],
                                color: couleurMoyenne(moyenne),
                              ),
                            const SizedBox(height: 8),
                            Text(
                              'TP : ${tp?.toStringAsFixed(2) ?? '—'}  •  '
                                  'DS : ${ds?.toStringAsFixed(2) ?? '—'}  •  '
                                  'Examen : ${ex?.toStringAsFixed(2) ?? '—'}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.grey,
                              ),
                            ),
                            Text(
                              'Enseignant : ${cours.nomEnseignant()}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- Détail des notes d'un cours (étudiant) ----------
class CourseGradesDetailPage extends StatelessWidget {
  final Cours cours;
  const CourseGradesDetailPage({super.key, required this.cours});

  @override
  Widget build(BuildContext context) {
    final data = AppData();
    final etu = data.currentEtudiant;
    final notesCours = data.notes
        .where((n) => n.etudiantId == etu.id && n.coursId == cours.id)
        .toList();
    final moyenne = etu.consulterMoyenne(cours.id);
    final tp = data.moyenneType(etu.id, cours.id, 'TP');
    final ds = data.moyenneType(etu.id, cours.id, 'DS');
    final ex = data.moyenneType(etu.id, cours.id, 'Examen');
    return Scaffold(
      appBar: AppBar(title: Text(cours.matiere)),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              color: kBlueLight,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text('Moyenne du cours',
                        style: TextStyle(color: Colors.grey)),
                    Text(
                      formatMoyenne(moyenne),
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: couleurMoyenne(moyenne),
                      ),
                    ),
                    Text(appreciationMoyenne(moyenne)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            _ligneDetail('TP (20 %)', tp),
            _ligneDetail('DS (30 %)', ds),
            _ligneDetail('Examen (50 %)', ex),
            const SizedBox(height: 16),
            const Text(
              'Toutes mes notes du cours',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: notesCours.isEmpty
                  ? const Center(
                child: Text('Aucune note publiée pour ce cours.'),
              )
                  : ListView.builder(
                itemCount: notesCours.length,
                itemBuilder: (context, index) {
                  final n = notesCours[index];
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: kBlue,
                        child: Text(
                          n.typeEvaluation,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                          ),
                        ),
                      ),
                      title: Text('${n.typeEvaluation} — ${n.valeur} / 20'),
                      subtitle: Text('Statut : ${n.statut}'),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ligneDetail(String label, double? valeur) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 16)),
          Text(
            valeur == null ? '—' : '${valeur.toStringAsFixed(2)} / 20',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: valeur == null ? Colors.grey : couleurMoyenne(valeur),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
//  QR PRÉSENCE — UC4 (étudiant : scanner) et UC5 (enseignant : générer)
// ============================================================================

// ---------- UC4 — Scanner le QR (étudiant) ----------
class QrScannerPage extends StatefulWidget {
  const QrScannerPage({super.key});

  @override
  State<QrScannerPage> createState() => _QrScannerPageState();
}

class _QrScannerPageState extends State<QrScannerPage> {
  bool _done = false;
  String _message = 'Scannez le QR affiché en classe';
  Color _messageColor = Colors.grey;
  final TextEditingController _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _register(String code) {
    final data = AppData();
    final etu = data.currentEtudiant;
    final resultat = etu.marquerPresenceParCode(code);
    if (resultat == 'ok') {
      final seance = data.seanceByCode(code);
      setState(() {
        _done = true;
        _message = 'Présence enregistrée !\n${seance?.matiere() ?? ''} — ${formatDateTime(DateTime.now())}';
        _messageColor = Colors.green;
      });
    } else if (resultat == 'deja') {
      setState(() {
        _message = 'Présence déjà enregistrée pour cette séance.';
        _messageColor = Colors.orange;
      });
    } else if (resultat == 'expire') {
      setState(() {
        _message = 'QR expiré. Scannez le nouveau code affiché.';
        _messageColor = Colors.orange;
      });
    } else {
      setState(() {
        _message = 'QR non reconnu. Ce n’est pas un code Facna.';
        _messageColor = Colors.red;
      });
    }
  }

  void _onDetect(BarcodeCapture capture) {
    if (_done) return;
    if (capture.barcodes.isEmpty) return;
    final code = capture.barcodes.first.rawValue;
    if (code == null || code.isEmpty) return;
    _register(code);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scanner le QR')),
      body: Column(
        children: [
          Expanded(
            flex: 3,
            child: MobileScanner(onDetect: _onDetect),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text(
                  _message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _messageColor,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _codeController,
                        decoration: const InputDecoration(
                          labelText: 'ou saisir le code (ex : FACNA-123456)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () {
                        final code = _codeController.text.trim();
                        if (code.isNotEmpty) _register(code);
                      },
                      child: const Text('Valider'),
                    ),
                  ],
                ),
                if (_done) ...[
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.check),
                    label: const Text('Terminé'),
                    style: ElevatedButton.styleFrom(backgroundColor: kTeal),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------- UC5 — Générer le QR (enseignant) ----------
class QrGeneratorPage extends StatefulWidget {
  final Seance seance;
  const QrGeneratorPage({super.key, required this.seance});

  @override
  State<QrGeneratorPage> createState() => _QrGeneratorPageState();
}

class _QrGeneratorPageState extends State<QrGeneratorPage> {
  int _secondsLeft = 60;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Premier code : celui de la séance (ou un nouveau code).
    if (widget.seance.code.isEmpty) {
      widget.seance.renouvelerCode();
    }
    AppData().currentSessionCode = widget.seance.code;
    AppData().currentSeanceId = widget.seance.id;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() {
        _secondsLeft--;
        if (_secondsLeft <= 0) {
          widget.seance.renouvelerCode();
          _secondsLeft = 60;
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = AppData();
    final presents = data.presencesOfSeance(widget.seance.id);
    final totalEtudiants = data.etudiants.length;
    return Scaffold(
      appBar: AppBar(title: const Text('QR de présence')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(
              widget.seance.matiere(),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            Text(
              '${widget.seance.jour} ${widget.seance.date} — '
                  '${widget.seance.heureDebut} à ${widget.seance.heureFin} — '
                  'Salle ${widget.seance.salle}',
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            const Text(
              'Affichez ce QR aux étudiants',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.white,
              child: QrImageView(
                data: widget.seance.code,
                version: QrVersions.auto,
                size: 240,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Code : ${widget.seance.code}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.timer, size: 16, color: Colors.grey),
                const SizedBox(width: 4),
                Text(
                  'Nouveau code dans $_secondsLeft s',
                  style: const TextStyle(color: Colors.grey),
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: _secondsLeft / 60,
              backgroundColor: Colors.grey[300],
              color: kTeal,
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Présents : ${presents.length} / $totalEtudiants',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            TeacherPresencesPage(seance: widget.seance),
                      ),
                    );
                  },
                  icon: const Icon(Icons.list),
                  label: const Text('Voir la liste'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: presents.isEmpty
                  ? const Center(
                child: Text(
                  'Aucun étudiant n’a encore scanné.',
                  style: TextStyle(color: Colors.grey),
                ),
              )
                  : ListView.builder(
                itemCount: presents.length,
                itemBuilder: (context, i) {
                  final p = presents[i];
                  return ListTile(
                    leading: const Icon(
                      Icons.check_circle,
                      color: Colors.green,
                    ),
                    title: Text(p.nomEtudiant()),
                    subtitle: Text('Code ${p.code}'),
                    trailing: Text(formatHeure(p.horodatage)),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- Liste des présents d'une séance (enseignant) ----------
class TeacherPresencesPage extends StatelessWidget {
  final Seance seance;
  const TeacherPresencesPage({super.key, required this.seance});

  @override
  Widget build(BuildContext context) {
    final data = AppData();
    final presents = data.presencesOfSeance(seance.id);
    final presentsIds = presents.map((p) => p.etudiantId).toSet();
    final absents =
    data.etudiants.where((e) => !presentsIds.contains(e.id)).toList();
    return Scaffold(
      appBar: AppBar(title: Text('Présences — ${seance.matiere()}')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${seance.jour} ${seance.date} — ${seance.heureDebut} à ${seance.heureFin} — Salle ${seance.salle}',
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            Text(
              'Présents (${presents.length})',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              flex: 2,
              child: presents.isEmpty
                  ? const Center(child: Text('Aucun présent.'))
                  : ListView.builder(
                itemCount: presents.length,
                itemBuilder: (context, i) {
                  final p = presents[i];
                  return ListTile(
                    leading: const Icon(
                      Icons.check_circle,
                      color: Colors.green,
                    ),
                    title: Text(p.nomEtudiant()),
                    trailing: Text(formatHeure(p.horodatage)),
                  );
                },
              ),
            ),
            const Divider(),
            Text(
              'Absents (${absents.length})',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              flex: 2,
              child: absents.isEmpty
                  ? const Center(child: Text('Aucun absent.'))
                  : ListView.builder(
                itemCount: absents.length,
                itemBuilder: (context, i) {
                  final e = absents[i];
                  return ListTile(
                    leading: const Icon(
                      Icons.cancel,
                      color: Colors.red,
                    ),
                    title: Text(e.nom),
                    subtitle: Text(e.email),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
//  ESPACE ENSEIGNANT — UC5, UC7, UC8, UC9, UC10
// ============================================================================
class TeacherHomePage extends StatefulWidget {
  const TeacherHomePage({super.key});

  @override
  State<TeacherHomePage> createState() => _TeacherHomePageState();
}

class _TeacherHomePageState extends State<TeacherHomePage> {
  @override
  Widget build(BuildContext context) {
    final data = AppData();
    final user = data.currentUser;
    final enseignant = user is Enseignant ? user : data.enseignants.first;
    final mesCours = enseignant.mesCours();
    final mesSeances = data.seances
        .where((s) => mesCours.any((c) => c.id == s.coursId))
        .toList();
    final mesListes = data.listesNotes
        .where((l) => l.enseignantId == enseignant.id)
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Espace Enseignant'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfilePage()),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Bonjour, ${enseignant.nom}',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            const Text(
              'Gérez vos séances, vos présences et vos notes.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 24),
            const Text(
              'Mes cours',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ...mesCours.map(
                  (c) => Card(
                child: ListTile(
                  leading: const Icon(Icons.book, color: kBlue),
                  title: Text(c.matiere),
                  subtitle: Text('Salle ${c.salle} — Coef ${c.coefficient}'),
                  trailing: TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => OcrNotesPage(cours: c),
                        ),
                      );
                    },
                    child: const Text('Notes OCR'),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Mes séances',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ...mesSeances.map(
                  (s) => Card(
                child: ListTile(
                  leading: const Icon(Icons.schedule, color: kTeal),
                  title: Text(s.matiere()),
                  subtitle: Text(
                    '${s.jour} ${s.date} — ${s.heureDebut} à ${s.heureFin} — Salle ${s.salle}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${s.nombrePresents()} présents'),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => QrGeneratorPage(seance: s),
                            ),
                          );
                          setState(() {});
                        },
                        child: const Text('QR'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                if (mesCours.isEmpty) return;
                final coursChoisi = await showDialog<Cours>(
                  context: context,
                  builder: (context) => SimpleDialog(
                    title: const Text('Choisir le cours'),
                    children: mesCours
                        .map(
                          (c) => SimpleDialogOption(
                        onPressed: () => Navigator.pop(context, c),
                        child: Text(c.matiere),
                      ),
                    )
                        .toList(),
                  ),
                );
                if (coursChoisi == null) return;
                final salle = coursChoisi.salle;
                final seance = data.demarrerSeance(coursChoisi, salle);
                if (!mounted) return;
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => QrGeneratorPage(seance: seance),
                  ),
                );
                setState(() {});
              },
              icon: const Icon(Icons.play_arrow),
              label: const Text('Démarrer une nouvelle séance'),
            ),
            const SizedBox(height: 24),
            Text(
              'Mes listes de notes (${mesListes.length})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ...mesListes.map(
                  (l) => Card(
                child: ListTile(
                  leading: const Icon(Icons.table_chart, color: kBlue),
                  title: Text('${l.matiere()} — ${l.typeEvaluation}'),
                  subtitle: Text(
                    'Importée le ${l.dateImport} — ${l.lignes.length} lignes — ${l.nombreCorrigees()} corrigée(s)',
                  ),
                  trailing: Chip(label: Text(l.statut)),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => OcrNotesPage(cours: data.coursById(l.coursId) ?? mesCours.first, listeExistante: l),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ChatPage()),
                );
              },
              icon: const Icon(Icons.chat),
              label: const Text('Chatbot Facna'),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- UC7 + UC8 + UC9 + UC10 — Notes par photo (OCR simulé) ----------
class OcrNotesPage extends StatefulWidget {
  final Cours cours;
  final ListeNotesImportee? listeExistante;
  const OcrNotesPage({super.key, required this.cours, this.listeExistante});

  @override
  State<OcrNotesPage> createState() => _OcrNotesPageState();
}

class _OcrNotesPageState extends State<OcrNotesPage> {
  ListeNotesImportee? _liste;
  File? _photoNotes;
  String _typeEvaluation = 'DS';
  final Map<int, TextEditingController> _controllers = {};

  @override
  void initState() {
    super.initState();
    _liste = widget.listeExistante;
    if (_liste != null) {
      _typeEvaluation = _liste!.typeEvaluation;
      _remplirControleurs();
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _remplirControleurs() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    _controllers.clear();
    if (_liste == null) return;
    for (final ligne in _liste!.lignes) {
      _controllers[ligne.id] =
          TextEditingController(text: ligne.valeurLue.toString());
    }
  }

  Future<void> _photographier(ImageSource source) async {
    try {
      final XFile? photo = await ImagePicker().pickImage(source: source);
      if (photo == null) return;
      final data = AppData();
      final user = data.currentUser;
      final enseignant =
      user is Enseignant ? user : data.enseignants.first;
      final liste = enseignant.photographierNotes(widget.cours);
      // Applique le type choisi dans la liste déroulante.
      liste.typeEvaluation = _typeEvaluation;
      setState(() {
        _photoNotes = File(photo.path);
        _liste = liste;
        _remplirControleurs();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Photo convertie en tableau (OCR). Vérifiez les valeurs.'),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Photo impossible : $e')),
      );
    }
  }

  void _corrigerLigne(LigneImportee ligne) {
    final controller = _controllers[ligne.id];
    if (controller == null) return;
    final valeur = double.tryParse(controller.text.trim());
    if (valeur == null || valeur < 0 || valeur > 20) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Valeur invalide (0 à 20).')),
      );
      return;
    }
    final data = AppData();
    final user = data.currentUser;
    final enseignant = user is Enseignant ? user : data.enseignants.first;
    setState(() {
      enseignant.corrigerLigne(ligne, valeur);
    });
  }

  void _verifierEtEnvoyer() {
    if (_liste == null) return;
    // Applique les corrections saisies dans les champs.
    for (final ligne in _liste!.lignes) {
      final controller = _controllers[ligne.id];
      if (controller == null) continue;
      final valeur = double.tryParse(controller.text.trim());
      if (valeur != null && valeur != ligne.valeurLue) {
        ligne.valeurLue = valeur;
        ligne.corrige = true;
      }
    }
    final data = AppData();
    final user = data.currentUser;
    final enseignant = user is Enseignant ? user : data.enseignants.first;
    final resultat = enseignant.verifierEtEnvoyer(_liste!);
    if (resultat.startsWith('ok:')) {
      final nb = resultat.split(':')[1];
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Tableau vérifié. $nb note(s) envoyée(s) à l’administrateur. Il publiera les notes quand le moment sera venu.',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(resultat)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Notes — ${widget.cours.matiere}')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Photographier la liste des notes',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Photographiez la feuille des notes : l’application la convertit '
                  'en tableau. Corrigez les valeurs si besoin, puis envoyez à '
                  'l’administrateur : il publiera les notes quand le moment sera venu.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _photographier(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera),
                    label: const Text('Appareil photo'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _photographier(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Galerie'),
                  ),
                ),
              ],
            ),
            if (_photoNotes != null) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(_photoNotes!, height: 180, fit: BoxFit.cover),
              ),
            ],
            if (_liste != null) ...[
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Tableau OCR — ${_liste!.lignes.length} lignes',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Chip(label: Text(_liste!.statut)),
                ],
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _typeEvaluation,
                decoration: const InputDecoration(
                  labelText: 'Type d’évaluation',
                  border: OutlineInputBorder(),
                ),
                items: const ['TP', 'DS', 'Examen']
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (v) {
                  if (v == null) return;
                  setState(() {
                    _typeEvaluation = v;
                    if (_liste != null) _liste!.typeEvaluation = v;
                  });
                },
              ),
              const SizedBox(height: 12),
              ..._liste!.lignes.map((ligne) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ligne.nomEtudiant(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                ligne.etudiantAssocie,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                              if (ligne.corrige)
                                const Text(
                                  'Corrigée',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.orange,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 80,
                          child: TextField(
                            controller: _controllers[ligne.id],
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Note',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.check, color: Colors.green),
                          onPressed: () => _corrigerLigne(ligne),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _verifierEtEnvoyer,
                icon: const Icon(Icons.send),
                label: const Text('Vérifier et envoyer les moyennes'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ============================================================================
//  ESPACE VENDEUR — UC12 + UC13 (vente en espèces, scan du QR de l'acheteur)
// ============================================================================
class SellerHomePage extends StatefulWidget {
  const SellerHomePage({super.key});

  @override
  State<SellerHomePage> createState() => _SellerHomePageState();
}

class _SellerHomePageState extends State<SellerHomePage> {
  Timer? _timer;
  int _secondesRestantes = 30;
  String _qrVendeur = '';

  @override
  void initState() {
    super.initState();
    _renouvelerQr();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _secondesRestantes--;
        if (_secondesRestantes <= 0) {
          _renouvelerQr();
        }
      });
    });
  }

  void _renouvelerQr() {
    final data = AppData();
    final user = data.currentUser;
    final vendeur = user is Vendeur
        ? user
        : data.utilisateurs.whereType<Vendeur>().first;
    _qrVendeur = data.renouvelerCodeVendeur(vendeur.id);
    _secondesRestantes = 30;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = AppData();
    final ventes = data.transactions
        .where((t) => t.type == 'Vente')
        .toList()
        .reversed
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Espace Vendeur'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfilePage()),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Mon QR vendeur',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            const Text(
              'Agent de l’administration. L’étudiant paie en espèces '
                  '(1 DT = 5 tickets) puis scanne ce QR : les tickets sont '
                  'envoyés immédiatement sur son compte.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            Card(
              color: kBlueLight,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      color: Colors.white,
                      child: QrImageView(
                        data: _qrVendeur,
                        version: QrVersions.auto,
                        size: 200,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Nouveau code dans $_secondesRestantes s',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: kBlue,
                      ),
                    ),
                    const Text(
                      'Le QR change toutes les 30 secondes.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Ventes récentes (${ventes.length})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ...ventes.take(10).map(
                  (t) => Card(
                    child: ListTile(
                      leading: const Icon(Icons.store, color: kBlue),
                      title: Text(
                        '${t.quantite} tickets — ${formatPrix(t.montant)}',
                      ),
                      subtitle: Text('${t.date} — ${t.nomDestinataire()}'),
                    ),
                  ),
                ),
            if (ventes.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Aucune vente.'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
//  ESPACE CANTINE — UC15 (valider le ticket)
// ============================================================================
class CanteenHomePage extends StatefulWidget {
  const CanteenHomePage({super.key});

  @override
  State<CanteenHomePage> createState() => _CanteenHomePageState();
}

class _CanteenHomePageState extends State<CanteenHomePage> {
  final TextEditingController _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _validerCode(String code) {
    final data = AppData();
    final user = data.currentUser;
    final cantine = user is Cantine ? user : data.utilisateurs.whereType<Cantine>().first;
    final resultat = cantine.validerTicket(code);
    if (resultat == 'ok') {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ticket validé. Bon appétit !')),
      );
      _codeController.clear();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(resultat)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = AppData();
    final enAttente = data.ticketsEnAttente;
    final valides = data.transactions
        .where((t) => t.type == 'Utilisation' && t.statut == 'Validé')
        .toList()
        .reversed
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Espace Cantine'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfilePage()),
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Valider un ticket',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'L’étudiant utilise 1 ticket dans son application et présente '
                  'le code. Validez-le ici : 1 ticket = 1 repas.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _codeController,
                    decoration: const InputDecoration(
                      labelText: 'Code du ticket (ex : TKT-ABC123)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () {
                    final code = _codeController.text.trim();
                    if (code.isNotEmpty) _validerCode(code);
                  },
                  child: const Text('Valider'),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              'Tickets en attente (${enAttente.length})',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.orange,
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              flex: 2,
              child: enAttente.isEmpty
                  ? const Center(
                child: Text('Aucun ticket en attente.'),
              )
                  : ListView.builder(
                itemCount: enAttente.length,
                itemBuilder: (context, index) {
                  final t = enAttente[index];
                  return Card(
                    child: ListTile(
                      leading: const Icon(
                        Icons.restaurant,
                        color: Colors.orange,
                      ),
                      title: Text(t.nomEmetteur()),
                      subtitle: Text('${t.date} — Code ${t.code}'),
                      trailing: ElevatedButton(
                        onPressed: () => _validerCode(t.code),
                        child: const Text('Valider'),
                      ),
                    ),
                  );
                },
              ),
            ),
            const Divider(),
            Text(
              'Tickets validés (${valides.length})',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              flex: 2,
              child: valides.isEmpty
                  ? const Center(child: Text('Aucun ticket validé.'))
                  : ListView.builder(
                itemCount: valides.length,
                itemBuilder: (context, index) {
                  final t = valides[index];
                  return ListTile(
                    leading: const Icon(
                      Icons.check_circle,
                      color: Colors.green,
                    ),
                    title: Text(t.nomEmetteur()),
                    subtitle: Text('${t.date} — Code ${t.code}'),
                    trailing: const Text('Validé'),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
//  ESPACE ADMINISTRATEUR — UC17 (valider une inscription) + UC18 (comptes)
// ============================================================================
class AdminHomePage extends StatefulWidget {
  const AdminHomePage({super.key});

  @override
  State<AdminHomePage> createState() => _AdminHomePageState();
}

class _AdminHomePageState extends State<AdminHomePage> {
  final TextEditingController _rechercheController = TextEditingController();
  String _recherche = '';
  String _categorie = 'Tous';

  @override
  void dispose() {
    _rechercheController.dispose();
    super.dispose();
  }

  void _allerVers(Widget page) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => page),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _changerRole(Utilisateur utilisateur) async {
    final data = AppData();
    final admin = data.currentUser is Administrateur
        ? data.currentUser as Administrateur
        : data.utilisateurs.whereType<Administrateur>().first;
    String nouveauRole = utilisateur.role;
    final confirme = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: Text('Changer le rôle de ${utilisateur.nom}'),
          content: DropdownButton<String>(
            value: nouveauRole,
            isExpanded: true,
            items: const ['Étudiant', 'Enseignant', 'Vendeur', 'Cantine', 'Administrateur']
                .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                .toList(),
            onChanged: (v) {
              if (v == null) return;
              setStateDialog(() => nouveauRole = v);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annuler'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Confirmer'),
            ),
          ],
        ),
      ),
    );
    if (confirme == true && nouveauRole != utilisateur.role) {
      final remplacant = admin.changerRole(utilisateur, nouveauRole);
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${remplacant.nom} est maintenant ${remplacant.role}.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = AppData();
    final stats = data.statistiques();
    final enAttente = data.inscriptionsEnAttente;
    final aPublier = data.listesAPublier;
    final comptes = data.utilisateurs.where((u) {
      if (_categorie != 'Tous' && u.role != _categorie) return false;
      if (_recherche.isEmpty) return true;
      final r = _recherche.toLowerCase();
      return u.nom.toLowerCase().contains(r) ||
          u.email.toLowerCase().contains(r) ||
          u.role.toLowerCase().contains(r);
    }).toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Espace Administrateur'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfilePage()),
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: _statCard('Comptes', '${stats['utilisateurs']}', Icons.people, kBlue)),
                const SizedBox(width: 8),
                Expanded(child: _statCard('En attente', '${stats['enAttente']}', Icons.hourglass_top, Colors.orange)),
                const SizedBox(width: 8),
                Expanded(child: _statCard('Présences', '${stats['presences']}', Icons.check_circle, Colors.green)),
                const SizedBox(width: 8),
                Expanded(child: _statCard('Tickets', '${stats['transactions']}', Icons.restaurant, kTeal)),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _rechercheController,
              decoration: const InputDecoration(
                labelText: 'Rechercher un compte (nom, email, rôle)',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _recherche = v.trim()),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [
                'Tous',
                'Étudiant',
                'Enseignant',
                'Vendeur',
                'Cantine',
                'Administrateur',
              ].map((c) {
                final nb = c == 'Tous'
                    ? data.utilisateurs.length
                    : data.utilisateurs.where((u) => u.role == c).length;
                return ChoiceChip(
                  label: Text('$c ($nb)'),
                  selected: _categorie == c,
                  onSelected: (_) => setState(() => _categorie = c),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            _navCard(
              'Emploi du temps',
              'Gérer les créneaux de la semaine',
              Icons.calendar_month,
              () => _allerVers(const EmploiDuTempsAdminPage()),
            ),
            _navCard(
              'DS / TP / Examens',
              'Planifier les évaluations',
              Icons.event_note,
              () => _allerVers(const EvaluationsAdminPage()),
            ),
            _navCard(
              'Notes à publier (${aPublier.length})',
              'Publier les notes envoyées par les enseignants',
              Icons.publish,
              () => _allerVers(const NotesAPublierPage()),
            ),
            _navCard(
              'Annonces',
              'Publier une annonce pour les étudiants',
              Icons.campaign,
              () => _allerVers(const AnnoncesAdminPage()),
            ),
            if (aPublier.isNotEmpty) ...[
              const SizedBox(height: 8),
              Card(
                color: Colors.orange[50],
                child: ListTile(
                  leading: const Icon(Icons.publish, color: Colors.orange),
                  title: Text('${aPublier.length} liste(s) de notes à publier'),
                  subtitle: const Text('Les enseignants ont envoyé leurs tableaux.'),
                  trailing: ElevatedButton(
                    onPressed: () => _allerVers(const NotesAPublierPage()),
                    child: const Text('Voir'),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            if (enAttente.isNotEmpty) ...[
              Text(
                'Inscriptions en attente (${enAttente.length})',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange,
                ),
              ),
              const SizedBox(height: 8),
              ...enAttente.map(
                    (u) => Card(
                  color: Colors.orange[50],
                  child: ListTile(
                    leading: const Icon(Icons.hourglass_top, color: Colors.orange),
                    title: Text(u.nom),
                    subtitle: Text('${u.email} — ${u.role} — QR ${u.identifiantQR}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ElevatedButton(
                          onPressed: () {
                            final admin = data.currentUser is Administrateur
                                ? data.currentUser as Administrateur
                                : data.utilisateurs.whereType<Administrateur>().first;
                            final message = admin.validerInscription(u);
                            setState(() {});
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(message)),
                            );
                          },
                          child: const Text('Valider'),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: () async {
                            final confirme = await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Rejeter l’inscription ?'),
                                content: Text('Supprimer la demande de ${u.nom} ?'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context, false),
                                    child: const Text('Annuler'),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.pop(context, true),
                                    child: const Text('Rejeter'),
                                  ),
                                ],
                              ),
                            );
                            if (confirme == true) {
                              final admin = data.currentUser is Administrateur
                                  ? data.currentUser as Administrateur
                                  : data.utilisateurs.whereType<Administrateur>().first;
                              final message = admin.rejeterInscription(u);
                              setState(() {});
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(message)),
                              );
                            }
                          },
                          child: const Text('Rejeter'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            Text(
              'Tous les comptes (${comptes.length})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: comptes.isEmpty
                  ? const Center(child: Text('Aucun compte trouvé.'))
                  : ListView.builder(
                itemCount: comptes.length,
                itemBuilder: (context, index) {
                  final u = comptes[index];
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: u.estValide ? kBlue : Colors.orange,
                        child: Text(
                          u.nom.isEmpty ? '?' : u.nom[0],
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                      onTap: () => _allerVers(AdminAccountDetailPage(utilisateur: u)),
                      title: Text(u.nom),
                      subtitle: Text('${u.email} — ${u.role} — ${u.statutValidation}'),
                      trailing: PopupMenuButton<String>(
                        onSelected: (choix) {
                          if (choix == 'role') {
                            _changerRole(u);
                          } else if (choix == 'supprimer') {
                            final admin = data.currentUser is Administrateur
                                ? data.currentUser as Administrateur
                                : data.utilisateurs.whereType<Administrateur>().first;
                            final message = admin.supprimerCompte(u);
                            setState(() {});
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(message)),
                            );
                          }
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(value: 'role', child: Text('Changer le rôle')),
                          PopupMenuItem(value: 'supprimer', child: Text('Supprimer le compte')),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _navCard(String titre, String sousTitre, IconData icone, VoidCallback onTap) {
    return Card(
      child: ListTile(
        leading: Icon(icone, color: kBlue),
        title: Text(titre),
        subtitle: Text(sousTitre),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  Widget _statCard(String titre, String valeur, IconData icone, Color couleur) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Icon(icone, color: couleur),
            const SizedBox(height: 4),
            Text(
              valeur,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            Text(
              titre,
              style: const TextStyle(fontSize: 11, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
//  ESPACE ADMINISTRATEUR — COMPTES, EMPLOI DU TEMPS, ÉVALUATIONS, NOTES, ANNONCES
// ============================================================================

// ---------- Détail d'un compte (administrateur) ----------
class AdminAccountDetailPage extends StatefulWidget {
  final Utilisateur utilisateur;
  const AdminAccountDetailPage({super.key, required this.utilisateur});

  @override
  State<AdminAccountDetailPage> createState() => _AdminAccountDetailPageState();
}

class _AdminAccountDetailPageState extends State<AdminAccountDetailPage> {
  late String _roleChoisi;

  @override
  void initState() {
    super.initState();
    _roleChoisi = widget.utilisateur.role;
  }

  Administrateur _admin() {
    final data = AppData();
    return data.currentUser is Administrateur
        ? data.currentUser as Administrateur
        : data.utilisateurs.whereType<Administrateur>().first;
  }

  @override
  Widget build(BuildContext context) {
    final data = AppData();
    final u = widget.utilisateur;
    final etu = u is Etudiant ? u : null;
    final ens = u is Enseignant ? u : null;
    final moyenne = etu == null ? 0.0 : etu.moyenneGenerale();
    final nbPresences = etu == null ? 0 : data.presencesOfEtudiant(etu.id).length;
    return Scaffold(
      appBar: AppBar(title: Text(u.nom)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: CircleAvatar(
                radius: 36,
                backgroundColor: u.estValide ? kBlue : Colors.orange,
                child: Text(
                  u.nom.isEmpty ? '?' : u.nom[0],
                  style: const TextStyle(fontSize: 32, color: Colors.white),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _ligne('Nom', u.nom),
            _ligne('Email', u.email),
            _ligne('Rôle', u.role),
            _ligne('Statut', u.statutValidation),
            _ligne('QR', u.identifiantQR),
            if (u.numeroInscription.isNotEmpty) _ligne('N° inscription', u.numeroInscription),
            if (u.faculte.isNotEmpty) _ligne('Faculté', u.faculte),
            if (u.niveau.isNotEmpty) _ligne('Niveau', u.niveau),
            if (etu != null) ...[
              _ligne('Moyenne générale', moyenne > 0 ? moyenne.toStringAsFixed(2) : '—'),
              _ligne('Présences', '$nbPresences'),
            ],
            if (ens != null) ...[
              const SizedBox(height: 8),
              const Text(
                'Cours enseignés',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              ...ens.mesCours().map(
                    (c) => ListTile(
                      leading: const Icon(Icons.book, color: kBlue),
                      title: Text(c.matiere),
                      subtitle: Text('Salle ${c.salle} — Coef ${c.coefficient}'),
                    ),
                  ),
            ],
            const SizedBox(height: 16),
            const Text(
              'Changer le rôle',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            DropdownButton<String>(
              value: _roleChoisi,
              isExpanded: true,
              items: const ['Étudiant', 'Enseignant', 'Vendeur', 'Cantine', 'Administrateur']
                  .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _roleChoisi = v);
              },
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _roleChoisi == u.role
                  ? null
                  : () {
                      _admin().changerRole(u, _roleChoisi);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('${u.nom} est maintenant $_roleChoisi.')),
                      );
                      Navigator.pop(context, true);
                    },
              child: const Text('Appliquer le nouveau rôle'),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                if (!u.estValide)
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        final message = _admin().validerInscription(u);
                        setState(() {});
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(message)),
                        );
                      },
                      child: const Text('Valider'),
                    ),
                  ),
                if (!u.estValide) const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      final confirme = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Supprimer le compte ?'),
                          content: Text('Supprimer le compte de ${u.nom} ?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Annuler'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(context, true),
                              child: const Text('Supprimer'),
                            ),
                          ],
                        ),
                      );
                      if (confirme == true) {
                        _admin().supprimerCompte(u);
                        if (mounted) Navigator.pop(context, true);
                      }
                    },
                    child: const Text('Supprimer'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _ligne(String titre, String valeur) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 140,
            child: Text(titre, style: const TextStyle(color: Colors.grey)),
          ),
          Expanded(
            child: Text(valeur, style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}

// ---------- Emploi du temps (administrateur) ----------
class EmploiDuTempsAdminPage extends StatefulWidget {
  const EmploiDuTempsAdminPage({super.key});

  @override
  State<EmploiDuTempsAdminPage> createState() => _EmploiDuTempsAdminPageState();
}

class _EmploiDuTempsAdminPageState extends State<EmploiDuTempsAdminPage> {
  final _matiereController = TextEditingController();
  final _salleController = TextEditingController();
  final _enseignantController = TextEditingController();
  final _groupeController = TextEditingController(text: 'SI2-Gr1');
  final _debutController = TextEditingController(text: '08:30');
  final _finController = TextEditingController(text: '10:00');
  String _jour = 'Lundi';

  static const _jours = [
    'Lundi',
    'Mardi',
    'Mercredi',
    'Jeudi',
    'Vendredi',
    'Samedi',
  ];

  @override
  void dispose() {
    _matiereController.dispose();
    _salleController.dispose();
    _enseignantController.dispose();
    _groupeController.dispose();
    _debutController.dispose();
    _finController.dispose();
    super.dispose();
  }

  void _ajouter() {
    final matiere = _matiereController.text.trim();
    final salle = _salleController.text.trim();
    if (matiere.isEmpty || salle.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Matière et salle sont obligatoires.')),
      );
      return;
    }
    final data = AppData();
    data.emploiDuTemps.add(
      CreneauEmploi(
        id: data.nextId(),
        jour: _jour,
        heureDebut: _debutController.text.trim(),
        heureFin: _finController.text.trim(),
        matiere: matiere,
        salle: salle,
        enseignant: _enseignantController.text.trim(),
        groupe: _groupeController.text.trim(),
      ),
    );
    setState(() {
      _matiereController.clear();
      _salleController.clear();
      _enseignantController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = AppData();
    return Scaffold(
      appBar: AppBar(title: const Text('Emploi du temps')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Ajouter un créneau',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            DropdownButton<String>(
              value: _jour,
              isExpanded: true,
              items: _jours
                  .map((j) => DropdownMenuItem(value: j, child: Text(j)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _jour = v);
              },
            ),
            TextField(
              controller: _matiereController,
              decoration: const InputDecoration(
                labelText: 'Matière (ex : TP Programation java)',
              ),
            ),
            TextField(
              controller: _salleController,
              decoration: const InputDecoration(labelText: 'Salle (ex : Info 3)'),
            ),
            TextField(
              controller: _enseignantController,
              decoration: const InputDecoration(labelText: 'Enseignant'),
            ),
            TextField(
              controller: _groupeController,
              decoration: const InputDecoration(labelText: 'Groupe'),
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _debutController,
                    decoration: const InputDecoration(labelText: 'Début (08:30)'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _finController,
                    decoration: const InputDecoration(labelText: 'Fin (10:00)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _ajouter,
              child: const Text('Ajouter le créneau'),
            ),
            const SizedBox(height: 24),
            ..._jours.map((jour) {
              final creneaux =
                  data.emploiDuTemps.where((c) => c.jour == jour).toList();
              if (creneaux.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    jour,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: kBlue,
                    ),
                  ),
                  ...creneaux.map(
                    (c) => Card(
                      child: ListTile(
                        title: Text('${c.heureDebut}–${c.heureFin} — ${c.matiere}'),
                        subtitle: Text('${c.salle} — ${c.enseignant} — ${c.groupe}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () {
                            setState(() => data.emploiDuTemps.remove(c));
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }
}

// ---------- Calendrier DS / TP / Examens (administrateur) ----------
class EvaluationsAdminPage extends StatefulWidget {
  const EvaluationsAdminPage({super.key});

  @override
  State<EvaluationsAdminPage> createState() => _EvaluationsAdminPageState();
}

class _EvaluationsAdminPageState extends State<EvaluationsAdminPage> {
  final _matiereController = TextEditingController();
  final _dateController = TextEditingController(text: '2026-12-10');
  final _debutController = TextEditingController(text: '10:10');
  final _finController = TextEditingController(text: '11:40');
  final _salleController = TextEditingController();
  final _groupeController = TextEditingController(text: 'SI2-Gr1');
  String _type = 'DS';

  @override
  void dispose() {
    _matiereController.dispose();
    _dateController.dispose();
    _debutController.dispose();
    _finController.dispose();
    _salleController.dispose();
    _groupeController.dispose();
    super.dispose();
  }

  void _ajouter() {
    final matiere = _matiereController.text.trim();
    final date = _dateController.text.trim();
    final salle = _salleController.text.trim();
    if (matiere.isEmpty || date.isEmpty || salle.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Matière, date et salle sont obligatoires.')),
      );
      return;
    }
    final data = AppData();
    data.evaluations.add(
      Evaluation(
        id: data.nextId(),
        type: _type,
        matiere: matiere,
        date: date,
        heureDebut: _debutController.text.trim(),
        heureFin: _finController.text.trim(),
        salle: salle,
        groupe: _groupeController.text.trim(),
      ),
    );
    setState(() {
      _matiereController.clear();
      _salleController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = AppData();
    final evals = List<Evaluation>.from(data.evaluations)
      ..sort((a, b) => a.date.compareTo(b.date));
    return Scaffold(
      appBar: AppBar(title: const Text('DS / TP / Examens')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Planifier une évaluation',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            DropdownButton<String>(
              value: _type,
              isExpanded: true,
              items: const ['DS', 'TP', 'Examen']
                  .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _type = v);
              },
            ),
            TextField(
              controller: _matiereController,
              decoration: const InputDecoration(labelText: 'Matière (ex : JEE)'),
            ),
            TextField(
              controller: _dateController,
              decoration: const InputDecoration(labelText: 'Date (2026-12-10)'),
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _debutController,
                    decoration: const InputDecoration(labelText: 'Début (10:10)'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _finController,
                    decoration: const InputDecoration(labelText: 'Fin (11:40)'),
                  ),
                ),
              ],
            ),
            TextField(
              controller: _salleController,
              decoration: const InputDecoration(labelText: 'Salle (ex : Info 2)'),
            ),
            TextField(
              controller: _groupeController,
              decoration: const InputDecoration(labelText: 'Groupe'),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _ajouter,
              child: const Text('Ajouter l’évaluation'),
            ),
            const SizedBox(height: 24),
            if (evals.isEmpty)
              const Text(
                'Aucune évaluation planifiée.',
                style: TextStyle(color: Colors.grey),
              ),
            ...evals.map(
              (e) => Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: e.type == 'Examen'
                        ? Colors.red
                        : (e.type == 'DS' ? kBlue : kTeal),
                    child: Text(
                      e.type,
                      style: const TextStyle(color: Colors.white, fontSize: 10),
                    ),
                  ),
                  title: Text('${e.type} — ${e.matiere}'),
                  subtitle: Text(
                    '${e.date} ${e.heureDebut}–${e.heureFin} — ${e.salle} — ${e.groupe}',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () {
                      setState(() => data.evaluations.remove(e));
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- Notes à publier (administrateur) ----------
class NotesAPublierPage extends StatefulWidget {
  const NotesAPublierPage({super.key});

  @override
  State<NotesAPublierPage> createState() => _NotesAPublierPageState();
}

class _NotesAPublierPageState extends State<NotesAPublierPage> {
  @override
  Widget build(BuildContext context) {
    final data = AppData();
    final listes = data.listesAPublier;
    return Scaffold(
      appBar: AppBar(title: const Text('Notes à publier')),
      body: listes.isEmpty
          ? const Center(
              child: Text('Aucune liste en attente de publication.'),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: listes.length,
              itemBuilder: (context, index) {
                final liste = listes[index];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${liste.typeEvaluation} — ${liste.matiere()}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Importée le ${liste.dateImport} — ${liste.lignes.length} étudiant(s) — ${liste.statut}',
                          style: const TextStyle(color: Colors.grey),
                        ),
                        const SizedBox(height: 8),
                        ...liste.lignes.map(
                          (l) => Row(
                            children: [
                              Expanded(child: Text(l.nomEtudiant())),
                              Text(l.valeurLue.toStringAsFixed(2)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          onPressed: () async {
                            final confirme = await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Publier les notes ?'),
                                content: Text(
                                  'Les ${liste.lignes.length} étudiant(s) verront leur note de ${liste.typeEvaluation} ${liste.matiere()}.',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context, false),
                                    child: const Text('Annuler'),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.pop(context, true),
                                    child: const Text('Publier'),
                                  ),
                                ],
                              ),
                            );
                            if (confirme == true) {
                              final resultat = data.publierListe(liste);
                              setState(() {});
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    resultat.startsWith('ok:')
                                        ? '${resultat.split(':')[1]} note(s) publiée(s).'
                                        : resultat,
                                  ),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.publish),
                          label: const Text('Publier les notes'),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

// ---------- Annonces (administrateur) ----------
class AnnoncesAdminPage extends StatefulWidget {
  const AnnoncesAdminPage({super.key});

  @override
  State<AnnoncesAdminPage> createState() => _AnnoncesAdminPageState();
}

class _AnnoncesAdminPageState extends State<AnnoncesAdminPage> {
  final _titreController = TextEditingController();
  final _messageController = TextEditingController();

  @override
  void dispose() {
    _titreController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _ajouter() {
    final titre = _titreController.text.trim();
    final message = _messageController.text.trim();
    if (titre.isEmpty || message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Titre et message sont obligatoires.')),
      );
      return;
    }
    final data = AppData();
    data.annonces.add(
      Annonce(
        id: data.nextId(),
        titre: titre,
        message: message,
        date: formatDate(DateTime.now()),
      ),
    );
    setState(() {
      _titreController.clear();
      _messageController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = AppData();
    return Scaffold(
      appBar: AppBar(title: const Text('Annonces')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Nouvelle annonce',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            TextField(
              controller: _titreController,
              decoration: const InputDecoration(labelText: 'Titre'),
            ),
            TextField(
              controller: _messageController,
              decoration: const InputDecoration(labelText: 'Message'),
              maxLines: 3,
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _ajouter,
              child: const Text('Publier l’annonce'),
            ),
            const SizedBox(height: 24),
            if (data.annonces.isEmpty)
              const Text(
                'Aucune annonce.',
                style: TextStyle(color: Colors.grey),
              ),
            ...data.annonces.map(
              (a) => Card(
                child: ListTile(
                  leading: const Icon(Icons.campaign, color: kBlue),
                  title: Text(a.titre),
                  subtitle: Text('${a.message}\n${a.date}'),
                  isThreeLine: true,
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () {
                      setState(() => data.annonces.remove(a));
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- Onglet Calendrier (étudiant) : emploi du temps + évaluations ----------
class StudentCalendrierTab extends StatelessWidget {
  const StudentCalendrierTab({super.key});

  static const _jours = [
    'Lundi',
    'Mardi',
    'Mercredi',
    'Jeudi',
    'Vendredi',
    'Samedi',
  ];

  @override
  Widget build(BuildContext context) {
    final data = AppData();
    final evals = List<Evaluation>.from(data.evaluations)
      ..sort((a, b) => a.date.compareTo(b.date));
    return Scaffold(
      appBar: AppBar(title: const Text('Calendrier')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Emploi du temps',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ..._jours.map((jour) {
              final creneaux =
                  data.emploiDuTemps.where((c) => c.jour == jour).toList();
              if (creneaux.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    jour,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: kBlue,
                    ),
                  ),
                  ...creneaux.map(
                    (c) => ListTile(
                      title: Text('${c.heureDebut}–${c.heureFin} — ${c.matiere}'),
                      subtitle: Text('${c.salle} — ${c.enseignant}'),
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
              );
            }),
            const SizedBox(height: 16),
            const Text(
              'DS / TP / Examens',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (evals.isEmpty)
              const Text(
                'Aucune évaluation planifiée.',
                style: TextStyle(color: Colors.grey),
              ),
            ...evals.map(
              (e) => Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: e.type == 'Examen'
                        ? Colors.red
                        : (e.type == 'DS' ? kBlue : kTeal),
                    child: Text(
                      e.type,
                      style: const TextStyle(color: Colors.white, fontSize: 10),
                    ),
                  ),
                  title: Text('${e.type} — ${e.matiere}'),
                  subtitle: Text(
                    '${e.date} ${e.heureDebut}–${e.heureFin} — ${e.salle}',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
//  CHATBOT FACNA (Gemini)
// ============================================================================
class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController _controller = TextEditingController();
  final List<Map<String, String>> _messages = [];
  bool _loading = false;

  final List<String> _suggestions = [
    'Comment acheter des tickets ?',
    'Où voir ma moyenne ?',
    'Comment marquer ma présence ?',
    'C’est quoi Ftouri ?',
  ];

  @override
  void initState() {
    super.initState();
    _messages.add({
      'role': 'bot',
      'text': 'Bonjour ! Je suis le chatbot Facna. Pose-moi une question sur la présence, les tickets Ftouri ou tes notes.',
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _sendMessage([String? texteForce]) async {
    final text = (texteForce ?? _controller.text).trim();
    if (text.isEmpty) return;
    _controller.clear();
    setState(() {
      _messages.add({'role': 'user', 'text': text});
      _loading = true;
    });

    final apiKey = dotenv.env['GEMINI_API_KEY'] ?? '';
    if (apiKey.isEmpty) {
      setState(() {
        _messages.add({
          'role': 'bot',
          'text': 'Clé API manquante. Ajoute GEMINI_API_KEY dans le fichier .env.',
        });
        _loading = false;
      });
      return;
    }

    try {
      final response = await http.post(
        Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash:generateContent?key=$apiKey',
        ),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {
                  'text':
                  'Réponds en français, de façon courte et simple. Tu es l’assistant de l’application Facna (Smart Campus, FST Sidi Bouzid). Facna permet : marquer sa présence par QR (code qui change toutes les 60 s), acheter des tickets Ftouri (5 tickets = 1 DT pour les étudiants, 5 tickets = 2 DT pour le personnel, paiement en espèces), consulter sa moyenne (TP 20 % + DS 30 % + Examen 50 %), et l’enseignant peut photographier la liste des notes (OCR) puis envoyer les moyennes. Question : $text',
                },
              ],
            },
          ],
        }),
      );

      String reply;
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        reply = data['candidates'][0]['content']['parts'][0]['text'] as String;
      } else {
        reply = 'Erreur (${response.statusCode}). Vérifie la clé API.';
      }
      setState(() {
        _messages.add({'role': 'bot', 'text': reply});
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _messages.add({
          'role': 'bot',
          'text': 'Erreur de connexion. Vérifie Internet.',
        });
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chatbot Facna')),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isUser = msg['role'] == 'user';
                return Align(
                  alignment:
                  isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isUser ? kBlue : Colors.grey[300],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      msg['text'] ?? '',
                      style: TextStyle(
                        color: isUser ? Colors.white : Colors.black,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (_messages.length <= 1)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Wrap(
                spacing: 8,
                children: _suggestions
                    .map(
                      (s) => ActionChip(
                    label: Text(s),
                    onPressed: () => _sendMessage(s),
                  ),
                )
                    .toList(),
              ),
            ),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(8),
              child: CircularProgressIndicator(),
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      hintText: 'Écris ta question...',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: () => _sendMessage(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
