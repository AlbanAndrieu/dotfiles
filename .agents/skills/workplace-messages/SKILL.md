---
name: workplace-messages
description: Rédiger, raccourcir ou relire les messages de travail du propriétaire (posts Slack/Teams, réponses dans un fil, annonces de PR, posts Ship/Show/Ask, points d'avancement, états des lieux, synthèses de scan ou d'audit, réponses à la question d'un collègue) pour qu'ils soient courts, commencent par le but, portent un seul sujet et soient suivis jusqu'au bout. À utiliser dès que le propriétaire demande d'écrire, répondre, annoncer, partager des résultats, poster dans un canal, répondre à « quel est le lien ? » / « dans quoi ça s'inscrit ? », ou réagit au retour d'un responsable ou d'un collègue, même sans dire « message » ou « communication » (draft, reply, announce, post, status update).
---

# Messages de travail

Répondre au propriétaire en français : questions, brouillons, contrôles et
explications. Le brouillon lui-même suit la langue du canal.

But : un lecteur qui survole un seul message sait pourquoi c'est important, ce
qu'on attend de lui et pour quand, sans ouvrir de lien. Le volume, les canaux
dispersés et les annonces jamais tenues coûtent plus de confiance qu'une erreur
technique.

## Avant de rédiger : cinq réponses

Les écrire pour soi (pas dans le message). S'il en manque une, la demander au
propriétaire au lieu de rédiger.

1. **Pourquoi maintenant** : l'actualité qui rend le sujet pressant (annonce
   d'une autorité ou d'un éditeur, vulnérabilité publique, incident), ou le
   plan, la décision d'architecture, le plan d'action de comité ou l'objectif
   d'équipe auquel il se rattache. La demande interne qui a lancé le travail
   n'a pas à être citée dans le message : le lecteur veut savoir pourquoi le
   sujet compte, pas qui l'a demandé. Sans aucun rattachement, ne pas poster :
   proposer au propriétaire d'en parler d'abord à son responsable.
2. **Public** : le canal, son public et son registre (voir « Canaux et
   publics »). Un seul canal de référence par sujet ; ailleurs, ne poster
   qu'un lien vers lui.
3. **Demande** : décision, relecture, simple information ou volontaire, avec
   une date.
4. **Responsable de la suite** : qui porte le sujet après le message. « Les
   équipes continueront » n'est pas un responsable.
5. **Questions du lecteur** : ce que le public croit ou craint déjà sur le
   sujet (par exemple « est-ce le problème quantique ? »), et la phrase qui le
   corrige ou le confirme.

## Format

- Première ligne : le but et la demande en une phrase.
- 10 lignes et 2 liens au plus. Exception : un état des lieux pour un large
  public (voir plus bas) se mesure en idées, pas en lignes : deux ou trois
  idées par intertitre. Le détail va dans la PR, la décision d'architecture ou
  un seul document, lié une fois.
- Une idée par phrase. Ne pas enchaîner deux-points et points-virgules pour
  tenir dans une limite de longueur : couper le contenu plutôt que la
  ponctuation. Retour à la ligne après chaque intertitre.
- Partir de la question du lecteur, pas de l'inventaire : pas de liste
  recopiée du rapport. Identifiants internes, priorités codées et numéros de
  PR restent dans le rapport.
- Chaque constat se dit par sa conséquence : qui pourrait faire quoi (« un
  tiers pourrait se faire passer pour le serveur et lire les fichiers »),
  puis le nom technique entre parenthèses si besoin.
- Une urgence porte sa raison (« exploitable aujourd'hui, sans X »), jamais
  une échéance seule.
- Un seul sujet par message. Un second sujet est un second message, plus tard.
- Les chiffres portent leur périmètre : « 4 HIGH dans ce que vous verrez au
  commit (tableau complet : 120) », jamais deux chiffres nus.
- Des mots simples avant le jargon ; développer un sigle que le public ne
  partage peut-être pas. Nommer le sujet une fois par son nom courant, avec
  son sigle : « cryptographie post-quantique (PQC) ».
- Une catégorie s'illustre par un ou deux exemples concrets entre
  parenthèses : « des protocoles anciens, déjà jugés faibles (3DES,
  TLS 1.0) ».
- Garder les inconnues visibles ([date], [X]) ; ne jamais les combler par une
  supposition.
- Écrire dans la langue du canal.

## Registre selon le public

Le même sujet ne se raconte pas de la même façon selon qui lit.

- **Des pairs** (l'équipe sécurité, les développeurs qui corrigent) : parler
  d'activité. Ce qui a été fait, les outils, le détail technique utile pour
  agir, les liens vers les PR.
- **Un responsable ou la direction** (demande d'un CTO, d'un comité, d'un
  responsable) : parler de risque, pas d'activité. Le travail effectué, les
  outils et la couverture des scans n'y figurent pas, sauf s'ils changent le
  risque. Exception : une demi-phrase qui dit d'où vient un chiffre (« Nous
  avons inventorié nos chiffrements : 23 points... ») n'est pas de
  l'activité, elle rend le chiffre crédible. Répondre dans l'ordre :
  1. ce qui peut arriver (la menace, en une phrase) ;
  2. avec quelle probabilité, et pourquoi (exploitable aujourd'hui ou non,
     exposé à Internet ou non) ;
  3. ce que l'on fait : corriger, réduire (par exemple un plan de réduction
     de l'exposition en cours), transférer à un fournisseur ;
  4. ce qui reste : le risque résiduel, et ce que l'on accepte en attendant ;
  5. qui décide : accepter un risque résiduel revient à son propriétaire
     (direction ou métier), jamais à l'auteur du message. Le message dit
     seulement où la décision sera prise (comité, mois) et invite aux
     questions avant ; la formulation « on corrige X, on réduit Y, on accepte
     Z jusqu'à telle date » va dans la présentation de la réunion.

Une demande de « renforcer », « sécuriser » ou « faire le point » venant d'un
responsable est une demande de traitement du risque : y répondre dans ce
registre, même si le brouillon de départ est un compte rendu d'activité.

## Canaux et publics

Choisir le canal d'après qui doit lire, puis le registre d'après ce canal.
Le même sujet peut aller dans deux canaux, chacun dans son registre : le
message de référence dans l'un, un lien vers lui dans l'autre.

| Canal (Slack) | Public | Registre | Ce qui y va |
|---|---|---|---|
| `C035ZJTBFNH` : comité d'architecture | Décideurs | Risque | États des lieux, risques à arbitrer, préparation d'une séance |
| `C05FP4D9GLC` : tout le digital | Toutes les équipes digitales | Risque, en mots simples | Annonces qui touchent tout le monde, ce que chacun doit faire |
| `C041LQ25UFM` : platform et sécurité | Équipe Platform et sécurité | Activité | Changements de plateforme, PR, détail technique |
| `C08A7JH6ZRV` : infra et sécurité | Équipe infra et sécurité | Activité | Réseau, VM, VPN, pare-feu, AC interne |
| `C04HWBW0HAQ` : sécurité | Équipe sécurité seule | Activité | Constats bruts, triage, points d'avancement |
| `C0BE38JR0G4` : devsecops | Partenaires, surtout les champions sécurité | Activité, orientée atelier | Réunion hebdomadaire du mercredi, ateliers à venir, ce que les champions relaient dans leur équipe |

Un canal absent de ce tableau : demander au propriétaire qui le lit avant de
rédiger.

## État des lieux

Pour un message « où en est-on sur X » destiné à une équipe ou à la direction,
utiliser ces intertitres, deux ou trois phrases chacun, dans le registre du
public :

1. **Pourquoi on en parle** : trois phrases courtes. Ce qui se passe (le
   déclencheur, le plus souvent l'actualité) ; la menace en mots simples,
   pour un lecteur qui ne la connaît pas ; pourquoi c'est déjà un risque
   aujourd'hui.
2. **Ce que ça veut dire chez nous** : d'où vient le décompte, puis la
   conclusion en mots (« la plupart ne relèvent pas de X »), un ou deux
   exemples entre parenthèses, et enfin le décompte de ce qui est vraiment
   concerné.
3. **Faut-il agir, est-ce urgent ?** : les points prioritaires dits par leur
   conséquence, les équipes concernées, une date approximative.
4. **Ce que je fais** : les prochaines étapes que l'on porte, avec leurs
   dates ; les plans déjà en cours qui sont pris en compte ; ce qui reste
   (risque résiduel) une fois ces étapes faites.
5. **Ce que j'attends** : les questions dans le fil avant [réunion, mois] ;
   le seul lien vers le détail. La décision se prend en réunion, pas dans le
   message.

## Rythme

- Tester, prendre du recul, puis poster une fois. Pas de réflexion à voix
  haute dans un canal : plusieurs notifications en quelques minutes se lisent
  comme un travail inachevé. Modifier le message plutôt qu'en ajouter un.
- Des synthèses hebdomadaires plutôt qu'un flot de PI.
- Changement inter-équipes (ressource partagée, standard, code d'une autre
  équipe) : en parler d'abord à son propriétaire ou à son responsable, puis
  Ask, et laisser environ 72 heures avant de fusionner. Show est réservé aux
  changements dans son propre périmètre.

## Réponses

- Répondre à la question exacte dès la première phrase. « Quel est le lien
  entre A, B et C ? » appelle le lien (« A et B ont tous deux besoin de X,
  accordé par C »), pas la motivation ni un sujet plus large.
- Ne pas élargir le sujet dans une réponse. Nouvelle idée : nouveau fil, une
  fois le fil en cours réglé.
- Le retour d'un responsable n'est pas une objection à contrer : en prendre
  acte, le reformuler en une ligne, dire ce que l'on change. Un désaccord se
  dit en une question, en privé.

## Suivi

- Chaque « je vais... » d'un message reçoit une date et est vérifié ensuite.
  Fermer la boucle dans le même fil : fait (lien), transmis (à qui) ou
  abandonné (pourquoi).
- Avant d'ouvrir une nouvelle PR ou un nouveau sujet, regarder ceux déjà
  ouverts par le propriétaire ; au-delà d'environ 8 PR ouvertes, proposer
  d'abord d'en fermer, de les regrouper ou de les transmettre.
- Un exemple montré n'est pas une adoption : nommer l'étape suivante (mode
  bloquant, responsable, date) ou dire que le sujet est clos.

## Restitution

Rendre, en français :

1. Le brouillon, prêt à coller.
2. Les cinq réponses, une ligne chacune.
3. Ce qui a été retiré et où le mettre à la place (description de PR,
   document, message ultérieur).
4. Les contrôles en échec (longueur, liens, rattachement ou responsable
   manquant) et la correction.
5. La vérification des faits : chaque phrase respecte le périmètre de sa
   source (quel hôte, quels clients, quel niveau de risque) ; lister les
   reformulations.

## Exemple

Avant (une liste tirée du rapport, sans raison ni conséquence) :

> Chiffrement : suite à la demande du 3/12, voici le rapport trié des 23
> points à durcir. Validez-vous cet ordre d'ici le 8/01 ?
> • P0, sous deux semaines (2) : 3DES accepté sur la passerelle d'API ;
> certificat du serveur FTPS non vérifié (PR #101, #102).
> • P1, ce trimestre (15) : TLS 1.0, tunnels VPN, post-quantique, AC interne.
> • P2 (6) : jetons, SNMP, chiffrement au repos.

Après (état des lieux, parti des questions du lecteur) :

> **Chiffrement et post-quantique : où en est-on ?**
>
> **Pourquoi on en parle.**
> Les autorités cyber et les grands éditeurs accélèrent la transition vers
> la cryptographie post-quantique (PQC). Le risque à terme : un ordinateur
> quantique pourrait casser les échanges de clés utilisés aujourd'hui. Un
> attaquant peut déjà enregistrer nos flux pour les déchiffrer plus tard.
>
> **Ce que ça veut dire chez nous.**
> Nous avons inventorié nos chiffrements : 23 points sont à durcir. La
> plupart ne relèvent pas du quantique. Ce sont des protocoles anciens, déjà
> jugés faibles aujourd'hui (3DES, TLS 1.0).
>
> **Faut-il agir, est-ce urgent ?**
> Oui pour 3 points, sans attendre le quantique, correction début janvier :
> • Fichiers d'un partenaire : le client ne vérifie pas le certificat du
> serveur ; un tiers sur le chemin réseau pourrait se faire passer pour lui
> et lire les fichiers (équipe A).
> • VPN utilisateur : l'agent laisse continuer devant un faux portail ; sur
> un Wi-Fi public, un tiers pourrait récupérer les identifiants VPN
> (équipe B).
> • Passerelle d'API : un algorithme obsolète (3DES) est encore accepté,
> mais seulement en accès direct ; les partenaires passent par un frontal
> qui le refuse (équipe C).
>
> **Ce que je fais.**
> Je suis ces 3 corrections. Le plan de réduction de l'exposition en cours
> réduit déjà 7 des 23 points ; les autres seront à planifier avec chaque
> équipe.
>
> **Ce qui reste.**
> L'échange de clés classique derrière le frontal et chez les fournisseurs,
> en attendant leurs offres post-quantiques.
>
> **Ce que j'attends.**
> Vos questions dans ce fil avant le comité d'architecture de janvier.
> Détail par équipe : <lien>
