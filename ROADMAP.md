# WTB Games – Game Jam 2027 | Roadmap 28 jours

**Version 1.1 – 1er janvier 2027 – tableau de production opérationnel**

Dernière revue : 1er janvier 2027, 9 h 15 (Europe/Paris).

Projet indépendant de WTB Games, nom provisoire « VVPPGG – Édition GAME JAM ».

> [!IMPORTANT]
>
> **Priorité : une partie complète et amusante, jouable à 2–5 en ligne.** Date limite : 29 janvier 2027 à 6 h 59, heure de Paris. Cible interne : build prête le 26 janvier, soumission avant le 28 janvier au soir.

## Cadre de production

La direction créative valide les livrables. Dot assure le découpage technique, la préparation des tâches, le contrôle qualité et le suivi.

La méthode : une version testable à chaque étape. Un changement validé avant intégration. Code et commentaires en anglais. Aucune réutilisation de code ou d'assets VVPPGG. Les captures, prompts, versions et commits sont datés et conservés. Une courte vidéo quotidienne documente ce qui fonctionne réellement.

**Budget de temps :** 14 h actives la première semaine, 14 h la deuxième, 12 h la troisième, 8 h la quatrième jusqu'au 24, 4 h pour l'export et la préparation, 4 h de marge les deux derniers jours. Les tâches IA tournent en parallèle, mais les validations humaines gardent leur priorité.

## Semaine 1 · 1–7 janvier : socle technique

### J1 · 1er janvier — Initialisation

- [x] GDD V1.0 et calendrier des 28 jours : décisions et budget réunis.

- [ ] Initialiser le projet Godot dans le dépôt créé le 1er janvier et vérifier la version, l'export Windows et l'absence de fichiers provenant de VVPPGG.

- [ ] Préparer le journal de production daté. Choisir la piste réseau à tester et lancer les premiers briefs originaux voiture/avatar.

### J2 · 2 janvier — Connexion privée (dépend de J1)

- [ ] Créer et rejoindre un salon minimal avec un code de trois mots.

- [ ] Valider une connexion entre deux réseaux distincts. Chiffrer l'hébergement avant toute dépense.

### J3 · 3 janvier — Première voiture (dépend de J1)

- [ ] Obtenir une voiture provisoire jouable au clavier-souris avec physique arcade, collisions et caméra cockpit.

- [ ] Valider la sensation de conduite sur un parcours court, puis enregistrer le test et la version.

### J4 · 4 janvier — Conduite en ligne (dépend de J2 et J3)

- [ ] Relier la première voiture au réseau. Synchroniser position, mouvement et état partagé.

- [ ] Valider une session de conduite avec deux joueurs réels connectés à distance.

### J5 · 5 janvier — Sièges et rôles (dépend de J4)

- [ ] Permettre l'occupation des sièges, avec une caméra subjective et les droits d'interaction propres au conducteur et aux passagers.

- [ ] Tester changement de place en roulant, y compris les refus et les deux joueurs simultanés.

### J6 · 6 janvier — Deux voitures, cinq joueurs (dépend de J5)

- [ ] Permettre des parties à 2, 3, 4 et 5 clients. À cinq, imposer deux voitures au départ.

- [ ] Tester le regroupement des équipages et une place coffre verrouillée, en version provisoire.

### J7 · 7 janvier — Autoroute et trafic (dépend de J4–J6)

- [ ] Réaliser un corridor à six voies (3 par sens) traversables, avec sections réutilisables et circulation provisoire.

- [ ] Faire rouler deux voitures et cinq clients dans une session à distance sans désynchronisation bloquante.

- [ ] **Jalon J7 — SOCLE :** cinq clients rejoignent le salon et roulent dans deux voitures à distance réelle. Si le réseau ou la conduite n'est pas stable, stopper les ajouts jusqu'à correction.

## Semaine 2 · 8–14 janvier : boucle de jeu complète

### J8 · 8 janvier — Rythme de partie (dépend de J7)

- [ ] Créer des vagues d'action arcade fictives et des phases calmes, adaptées à la distance et au nombre de joueurs.

- [ ] Valider des rencontres lisibles avec le trafic ordinaire, sans interrompre la progression.

### J9 · 9 janvier — Inventaire (dépend de J5)

- [ ] Implémenter les trois catégories d'objets avec sélection 1/2/3, molette et utilisation par clic.

- [ ] Vérifier la disponibilité et la consommation des objets fictifs sur plusieurs clients.

### J10 · 10 janvier — Vie et réanimation (dépend de J6 et J9)

- [ ] Mettre en place les états de vie, réanimation par boisson et regroupement des équipages éliminés.

- [ ] Tester la récupération d'un seul joueur, d'un groupe de deux et de l'équipe de cinq. Défaite uniquement si tous sont éliminés.

### J11 · 11 janvier — État des véhicules (dépend de J4–J6)

- [ ] Ajouter vie globale, état visible de la carrosserie et consommation de carburant.

- [ ] Tester l'immobilisation, l'abandon et la réaffectation des joueurs dans une autre voiture.

### J12 · 12 janvier — Station-service (dépend de J7 et J9)

- [ ] Construire une station provisoire sécurisée à laquelle on peut accéder et revenir sur l'autoroute.

- [ ] Permettre de descendre et marcher uniquement en station. Tester la reprise de conduite et réaffectation des sièges.

### J13 · 13 janvier — Économie et boutique (dépend de J9, J11 et J12)

- [ ] Créer le portefeuille individuel, capital initial et récompenses de progression/événements. Prévoir des gains équilibrés par rôle.

- [ ] Acheter et recevoir des boissons, équipements fictifs, munitions de jeu et nouveaux véhicules. Vérifier les fonds insuffisants.

### J14 · 14 janvier — Première partie complète (dépend de J8–J13)

- [ ] Ajouter distance cible, victoire dès qu'un survivant arrive, défaite collective et retour au salon.

- [ ] Tester une partie complète avec deux joueurs réels, puis les cas clés à cinq. Enregistrer les résultats.

- [ ] **Jalon J14 — BOUCLE :** partie complète de bout en bout avec deux joueurs réels. Scénarios à cinq, station, achats, défaite et victoire testés. Aucun embellissement majeur ne doit masquer un blocage.

## Semaine 3 · 15–20 janvier : contenu, identité et finition

### J15 · 15 janvier — Dépannage (dépend de J11–J13)

- [ ] Permettre remorquage, abandon ou dépanneuse payante dans un format arcade simple.

- [ ] Valider la panne du dernier véhicule et l'impossibilité de gagner en restant à l'arrêt.

### J16 · 16 janvier — Validation de la DA (dépend du premier lot 3D)

- [ ] Intégrer le premier véhicule, station et avatar originaux, avec cinq variantes de couleur.

- [ ] Vérifier cockpit, positions assises, sortie en station, silhouette, rendu et import Godot.

### J17 · 17 janvier — Garage (dépend de J16)

- [ ] Intégrer les voitures achetables les unes après les autres, objectif de plus de six modèles si validables.

- [ ] Vérifier chaque cockpit, les sièges et les collisions avant intégration. Signaler à la direction créative tout modèle à reporter.

### J18 · 18 janvier — Environnements (dépend de J7 et du lot décor)

- [ ] Intégrer désert, forêt dense et côte sous forme modulaire. Ajouter variantes de véhicules de circulation.

- [ ] Tester les transitions, la visibilité et le chargement à vitesse de jeu.

### J19 · 19 janvier — Ambiance et boissons (dépend de J9 et J18)

- [ ] Ajouter cycle jour/nuit, éclairage, effets visuels et audio. Tester cohérence et lisibilité.

- [ ] Finaliser plusieurs boissons aux effets distincts, dont réanimation, et vérifier leurs icônes et états en jeu.

### J20 · 20 janvier — Interface complète (dépend de J13–J19)

- [ ] Afficher distance, vie, carburant, portefeuille, inventaire et messages d'équipe de manière lisible en cockpit.

- [ ] Jouer une session de groupe proche de la version finale. Corriger les défauts de lecture ou d'interaction.

- [ ] **Jalon J20 — CONTENU :** gameplay cohérent avec la DA et boucle stable. Tout ajout restant dépend du temps et des tests.

## Semaine 4 · 21–28 janvier : stabilisation et soumission

### J21 · 21 janvier — Durée et rythme (dépend de J20)

- [ ] Mesurer la durée du parcours à deux et cinq joueurs. Ajuster distance et espacement aléatoire des stations.

- [ ] Vérifier qu'une partie complète offre au moins 30 minutes de gameplay et qu'aucune panne n'est inévitable par hasard.

### J22 · 22 janvier — Équilibrage (dépend de J21)

- [ ] Tester difficulté, ressources, coût des achats et dépannage. Vérifier que conducteur et passagers ont des décisions utiles.

- [ ] Geler les nouvelles mécaniques, classer les bugs bloquants et les améliorations facultatives.

### J23 · 23 janvier — Fiabilité (dépend de J20–J22)

- [ ] Tester salon, déconnexions, redémarrage, hôte et reprise des états. Corriger les défauts bloquants.

- [ ] Mesurer stabilité, mémoire, fluidité et transitions entre environnements sur la machine Windows de référence.

### J24 · 24 janvier — Playtest final (dépend de J23)

- [ ] Organiser un test de partie complète d'au moins 30 minutes avec un groupe et noter les anomalies.

- [ ] Corriger les défauts critiques et vérifier les commandes. Mode infini seulement si tous les jalons obligatoires sont verts.

### J25 · 25 janvier — Export Windows (dépend de J24)

- [ ] Créer le ZIP autonome (≤ 512 Mio) et vérifier le lancement sur une machine sans Godot installé.

- [ ] Contrôler licences, crédits, déclaration IA, journal daté. Préparer la capture de gameplay réel.

### J26 · 26 janvier — Candidate et trailer (dépend de J25)

- [ ] Valider une build candidate prête à être soumise. Préparer la page itch.io en brouillon.

- [ ] Préparer trailer ≥ 60 secondes dont ≥ 30 secondes non montées. Vérifier règlement final et accès Discord/Twitch/itch.io.

### J27 · 27 janvier — Recette finale (dépend de J26)

- [ ] Rejouer la candidate sur PC propre. Corriger uniquement les anomalies critiques et vérifier à nouveau le ZIP.

- [ ] Préparer le formulaire, la liste des outils IA et les justificatifs datés de création.

### J28 · 28 janvier — Soumission (dépend de J27)

- [ ] Validation finale de la direction créative : build, page itch.io, trailer, crédits et conditions du concours.

- [ ] Après son accord, publier gratuitement et soumettre avant le 28 janvier au soir. Vérifier le statut. Dernière limite 29 janvier, 6 h 59 à Paris.

- [ ] **Jalon J28 — LIVRAISON :** ZIP autonome fonctionnel, accès en ligne de 2 à 5 joueurs, partie d'au moins 30 minutes, début et fin vérifiés, trailer et dossier administratifs conformes.

## Production 3D en parallèle

Les tâches de génération d'assets démarrent après validation de chaque brief. Elles ne bloquent pas le code, qui utilise des placeholders. Chaque livraison doit être importable dans Godot, contrôlée et datée. Les modèles et assets originaux de VVPPGG restent hors de ce projet.

- [ ] **Lot A — J1–J7 :** premier véhicule automobile original, intérieur et sièges, avatar commun en cinq couleurs. Valider un premier modèle avant la série.

- [ ] **Lot B — J8–J16 :** variantes de voitures originales, trafic, station modulaire et accessoires. Contrôle import et rendu.

- [ ] **Lot C — J12–J18 :** modules désert, forêt dense et côte. Végétation, accessoires et éléments visuels routiers.

- [ ] **Lot D — J14–J19 :** visuels originaux des boissons et objets de jeu, interface et sons autorisés. Contrôler cohérence et licences.

L'architecture de véhicules doit être commune pour éviter de répéter six fois le travail. Ne pas engager la production en série avant d'avoir validé un modèle côté conduite, cockpit et places. Les identités visuelles doivent rester consistantes avec le cartoon 3D coloré inspiré de Hit & Run et Cel Damage.

## Arbitrages et risques à surveiller

- **Réseau et salons privés :** plus gros risque technique. Test à distance dès J2, cinq clients au plus tard J7. Respecter le budget et privilégier une solution réversible, sans compte utilisateur spécifique au jeu.

- **Carrosseries et nombreux cockpits :** ambition de plus de six modèles. Produire par étapes, avec une architecture commune. Si la cadence 3D est insuffisante, faire arbitrer le nombre de véhicules par la direction créative.

- **Remorquage, déplacements et stations :** maintenir ces interactions simples en première version. Ne pas créer de monde ouvert ni d'intérieurs complexes hors de ce qui sert le gameplay.

- **Budget de téléchargement :** un seul ZIP itch.io de 512 Mio maximum. Surveiller l'export dès les prototypes. Optimiser modèles, textures et audio en amont et éviter des dépendances externes.

- **Mode infini :** bonus uniquement après la stabilité de la partie principale. Pas une condition de livraison.

- **Éligibilité :** projet entièrement neuf, preuves de création datées, droits sur tous les contenus, outils IA déclarés. Vérifier les comptes et autorisations Discord, Twitch et itch.io.

## Contrôle quotidien

En journée : lancer les tâches isolées approuvées et récupérer les résultats. En soirée : tester le dernier lot, décider ce qui est validé, identifier un seul blocage majeur à traiter, puis enregistrer le devlog. Aucun objectif journalier ne doit être considéré terminé sans test ou livrable vérifiable.

Pour le devlog : jour N/28, une avancée montrable, un défi ou une correction, un prochain objectif. Rester factuel et conserver les commits, captures, exports, prompts et sources.

Le [règlement officiel](https://joinaigamejam.com/#/rules) et ses conditions finales priment sur la présente feuille de route.
