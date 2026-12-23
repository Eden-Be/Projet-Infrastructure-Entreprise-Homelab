# Infrastructure d'entreprise en homelab — AD, GPO, GLPI, PKI, pfSense, sauvegarde

Mise en place complète, en solo, du système d'information d'une petite entreprise virtualisé avec VMware Workstation : Active Directory, DNS, DHCP, stratégies de groupe, serveur de fichiers, pare-feu pfSense, GLPI relié à l'annuaire en HTTPS, autorité de certification interne, automatisation PowerShell, durcissement et sauvegarde/restauration testées.

![Windows Server](https://img.shields.io/badge/Windows_Server-2022-0078D6?logo=windows&logoColor=white)
![Active Directory](https://img.shields.io/badge/Active_Directory-DS%20%2F%20DNS%20%2F%20DHCP-0078D6)
![pfSense](https://img.shields.io/badge/pfSense-CE_2.6.0-212121?logo=pfsense&logoColor=white)
![GLPI](https://img.shields.io/badge/GLPI-11.0.14-2F3F5C)
![Ubuntu](https://img.shields.io/badge/Ubuntu-24.04-E95420?logo=ubuntu&logoColor=white)
![VMware](https://img.shields.io/badge/VMware-Workstation-607078?logo=vmware&logoColor=white)
![PowerShell](https://img.shields.io/badge/PowerShell-5391FE?logo=powershell&logoColor=white)
![Status](https://img.shields.io/badge/Statut-Fonctionnel-brightgreen)

## Vue d'ensemble

Ce projet reproduit, sur un seul PC (i5-10400F, 16 Go de RAM), l'infrastructure d'une PME : un contrôleur de domaine, un serveur de fichiers qui héberge aussi l'autorité de certification et les sauvegardes, un serveur Linux de gestion de parc (GLPI), un poste client et un pare-feu pfSense qui donne l'accès Internet. Chaque brique a été installée, vérifiée par un test concret.

Contrainte volontaire : **5 machines virtuelles seulement** pour tenir dans 16 Go de RAM, sans en créer de nouvelle pour les derniers laboratoires.

## Architecture

```mermaid
flowchart LR
    NET((Internet))

    subgraph NAT["VMnet8 — NAT — 192.168.116.0/24"]
        NET
    end

    PF["pfSense CE 2.6.0<br/>WAN : 192.168.116.131<br/>LAN : 192.168.10.254"]

    subgraph LAN["VMnet2 — Host-only — 192.168.10.0/24"]
        direction TB
        DC["DC01 — Windows Server 2022<br/>192.168.10.10<br/>AD DS · DNS · DHCP"]
        FS["FS01 — Windows Server<br/>Fichiers · AD CS (PKI) · Sauvegardes"]
        LX["LNX01 — Ubuntu 24.04<br/>192.168.10.30<br/>GLPI · Apache · MariaDB"]
        PC["PC01 — Windows 10<br/>DHCP"]
    end

    NET <--> PF
    PF <--> DC
    PF <--> FS
    PF <--> LX
    PF <--> PC
    DC <--> FS
    DC <--> LX
    DC <--> PC
```

| Machine | Système | Adresse | Rôle |
|---|---|---|---|
| **DC01** | Windows Server 2022 | 192.168.10.10 | Contrôleur de domaine `entreprise.lab`, DNS, DHCP |
| **FS01** | Windows Server | 192.168.10.20 | Serveur de fichiers, autorité de certification `ENTREPRISE-CA`, cible des sauvegardes |
| **LNX01** | Ubuntu 24.04 | 192.168.10.30 | GLPI 11 (Apache, PHP 8.3, MariaDB), joint au domaine |
| **PC01** | Windows 10 | DHCP (.100) | Poste client du domaine |
| **pfSense** | pfSense CE 2.6.0 | LAN 192.168.10.254 · WAN 192.168.116.131 | Routage NAT et accès Internet |

## Compétences démontrées

- **Active Directory** : domaine, unités d'organisation, comptes, groupes selon le modèle **AGDLP**, comptes de service, corbeille AD.
- **DNS et DHCP** : étendue, options 003/006/015, baux clients.
- **Stratégies de groupe** : fond d'écran, lecteurs réseau, restrictions, durcissement des postes et des serveurs.
- **Serveur de fichiers** : partages par service, permissions NTFS et de partage, disque de données séparé.
- **Réseau et sécurité** : pfSense (NAT, interfaces WAN/LAN), segmentation VMware.
- **PKI** : autorité racine d'entreprise, modèle de certificat personnalisé, HTTPS sur GLPI.
- **GLPI** : installation sur Linux, authentification LDAP sur l'AD, gestion de tickets.
- **Automatisation PowerShell** : création d'utilisateurs en masse avec mode simulation, audit AD planifié.
- **Durcissement** : SMBv1 désactivé, NTLMv2 seul, audit avancé, **LAPS**, verrouillage de compte.
- **Sauvegarde et restauration** : état du système du DC, fichiers, base de données, avec trois restaurations réellement testées.
- **Diagnostic** : `gpresult`, `dcdiag`, journaux Windows, `wbadmin`, `mount`, `netplan`.

## Ce qui a été mis en place

| Composant | Détail |
|---|---|
| **Annuaire** | OU `Entreprise` (Utilisateurs par service, Ordinateurs, Serveurs, Groupes, Comptes_Service), groupes `GG_` et `GDL_` |
| **DHCP/DNS** | Étendue 192.168.10.100 – .200, passerelle `192.168.10.254`, DNS `192.168.10.10`, domaine `entreprise.lab` |
| **GPO** | Fond d'écran, lecteurs réseau par service, restriction du panneau de configuration, `GPO_Durcissement_Postes`, verrouillage de compte |
| **FS01** | Partages `Commun`, `Compta`, `RH`, `Informatique` sur un disque de données ; partage caché `Sauvegardes$` sur un second disque |
| **PKI** | `ENTREPRISE-CA` (racine d'entreprise), modèle « Serveur Web Entreprise », certificat émis pour `glpi.entreprise.lab` |
| **GLPI** | Version 11.0.14, liaison LDAP à l'AD (16 entrées lues), HTTPS avec le certificat de la PKI, profil Technicien pour l'équipe informatique |
| **pfSense** | WAN en NAT (VMnet8), LAN en `192.168.10.254`, accès Internet pour tout le lab |
| **Automatisation** | `Creer-Utilisateurs.ps1` (avec `-Simulation`), `Audit-AD.ps1` planifié chaque lundi à 07h00 |
| **Durcissement** | SMBv1 désactivé, NTLMv2 uniquement, Autorun désactivé, verrouillage de session à 10 min, audit avancé, LAPS, pare-feu piloté par GPO |
| **Sauvegarde** | État du système de DC01 (`wbadmin`), volume de données de FS01, base et fichiers GLPI (`backup-glpi.sh`) vers `\\FS01\Sauvegardes$` |

## Aperçu

Quelques captures illustrant la configuration réalisée et son fonctionnement effectif. Le jeu complet est dans [`screenshots/`](screenshots/) et détaillé dans le compte-rendu.

**Groupes Active Directory** — OU `Groupes` avec les groupes globaux `GG_` (par service) et les groupes de domaine local `GDL_` (accès aux dossiers) : le modèle AGDLP.

![Groupes AD](screenshots/ad-structure-groupes.png)

**Options DHCP** — Options d'étendue de DC01 : routeur `192.168.10.254` (pfSense), serveur DNS `192.168.10.10` et domaine `entreprise.lab`.

![Options DHCP](screenshots/dhcp-options.png)

**Bail DHCP obtenu par un client** — PC01 a reçu `192.168.10.100` : le DHCP fonctionne réellement, pas seulement la configuration.

![Bail DHCP de PC01](screenshots/dhcp-bail-pc01.png)

**GPO liées aux utilisateurs** — `GPO_Fond_Ecran` (l'image est lue sur `\\FS01\Commun\Fond.jpg`) et `GPO_Restriction` sont liées à l'OU `Utilisateurs`. La colonne « Appliqué : Non » désigne l'option « Appliqué » (*Enforced*) du lien, non activée par défaut ; le lien est bien activé.

![GPO utilisateurs](screenshots/gpo-liste-utilisateurs.png)

**Application des GPO côté utilisateur** — `gpresult /r` sur PC01 pour `pdurand` : GPO `GPO_Lecteur_Informatique`, `GPO_Fond_Ecran`, `GPO_Restriction` et appartenance aux groupes `GG_Informatique`, `GDL_Commun_Lecture`, `GDL_Informatique`.

![gpresult utilisateur](screenshots/gpresult-pc01.png)

**Application des GPO côté ordinateur** — `gpresult /scope computer /r` en administrateur : `GPO_Durcissement_Postes` est appliquée à PC01 depuis `DC01.entreprise.lab`.

![gpresult ordinateur](screenshots/gpresult-pc01-ordinateur.png)

**Durcissement : sécurité réseau et audit** — NTLMv2 uniquement (LM et NTLM refusés), verrouillage de session après 600 secondes, audit avancé de la gestion des comptes.

![Durcissement réseau](screenshots/gpo-durcissement-reseau.png)

**Durcissement : SMBv1 désactivé** — Préférences de registre : `SMB1 = 0` côté serveur et `mrxsmb10\Start = 4` côté client pour désactiver le pilote SMBv1.

![SMBv1](screenshots/gpo-durcissement-smb1.png)

**Serveur de fichiers FS01** — Partages métier sur `E:\Partages`, partage caché `Sauvegardes$` sur `F:`, et dossier `CertEnroll` créé par l'autorité de certification hébergée sur ce serveur.

![Partages FS01](screenshots/fs01-partages.png)

**Pare-feu pfSense** — Tableau de bord : WAN en `192.168.116.131` (NAT) et LAN en `192.168.10.254`, tous deux actifs.

![Dashboard pfSense](screenshots/pfsense-dashboard.png)

**Certificat émis par la PKI** — Certificat délivré à `glpi.entreprise.lab` par `ENTREPRISE-CA` avec le modèle « Serveur Web Entreprise », valable un an.

![Certificat GLPI](screenshots/pki-certificat-glpi.png)

**GLPI relié à l'AD** — Test LDAP réussi : connexion TCP, base DN, authentification et recherche (16 entrées trouvées).

![LDAP GLPI](screenshots/glpi-ldap.png)

**GLPI en HTTPS : un ticket de bout en bout** — Incident « Le lecteur S: ne se monte plus » ouvert et pris en charge par un technicien issu de l'AD, sur `https://glpi.entreprise.lab`.

![Ticket GLPI](screenshots/glpi-https-ticket.png)

**Création d'utilisateurs en masse (mode simulation)** — `Creer-Utilisateurs.ps1 -Simulation` affiche ce qui serait créé (chemin LDAP exact de chaque compte) sans rien écrire dans l'annuaire.

![Simulation PowerShell](screenshots/powershell-creation-users.png)

**Sauvegarde de l'état du système** — `wbadmin get versions` sur DC01 : sauvegarde du 23/12/2026 stockée sur `\\FS01\Sauvegardes$\DC01`, permettant de récupérer volumes, fichiers, applications et état du système.

![wbadmin](screenshots/wbadmin-versions.png)

## Restaurations testées

Une sauvegarde n'a de valeur que si elle a été restaurée. Trois scénarios ont été validés :

| Scénario | Méthode | Résultat |
|---|---|---|
| Fichier supprimé sur FS01 | Sauvegarde Windows Server → Récupérer | Fichier revenu avec son contenu |
| Utilisateur supprimé de l'AD | Corbeille AD (Centre d'administration Active Directory → *Deleted Objects*) | Compte restauré dans son OU, **avec son groupe** |
| Ticket GLPI purgé | Rechargement du dump SQL avec `mariadb` | Ticket réapparu |

## Scripts

| Fichier | Rôle |
|---|---|
| [`scripts/Creer-Utilisateurs.ps1`](scripts/Creer-Utilisateurs.ps1) | Crée les comptes depuis un CSV : identifiant sans accents, anti-doublon, OU et groupe `GG_` créés au besoin, journal, option `-Simulation` |
| [`scripts/Audit-AD.ps1`](scripts/Audit-AD.ps1) | Trois rapports CSV : comptes inactifs depuis 90 jours, mots de passe sans expiration, membres des administrateurs du domaine |
| [`scripts/backup-glpi.sh`](scripts/backup-glpi.sh) | Dump de la base, archive des fichiers, rétention de 7 jours, copie vers FS01 |
| [`scripts/utilisateurs-exemple.csv`](scripts/utilisateurs-exemple.csv) | Données fictives pour tester la création en masse |

Aucun mot de passe n'est stocké dans le dépôt : le script PowerShell le demande à l'exécution et le script de sauvegarde lit ses identifiants dans un fichier local exclu par `.gitignore`.

## Documentation complète

Le compte-rendu détaillé (topologie, plan d'adressage, procédures pas à pas, justification de chaque étape et jeu complet de captures) est disponible dans [`Compte-rendu/compte-rendu-complet.pdf`](Compte-rendu/compte-rendu-complet.pdf).

## Structure du dépôt

```
Projet-Infrastructure-Entreprise-Homelab/
├── README.md
├── .gitignore
├── Compte-rendu/
│   └── compte-rendu-complet.pdf
├── scripts/
│   ├── Creer-Utilisateurs.ps1
│   ├── Audit-AD.ps1
│   ├── backup-glpi.sh
│   └── utilisateurs-exemple.csv
└── screenshots/
    └── (captures .png)
```

## Environnement

- VMware Workstation (réseaux Host-only VMnet2 et NAT VMnet8)
- Windows Server 2022, Windows 10, Ubuntu 24.04, pfSense CE 2.6.0
- Rôles et outils : AD DS, DNS, DHCP, AD CS, Sauvegarde Windows Server, GPO, LAPS, GLPI, Apache, MariaDB, PowerShell, rsync

## Auteur

Projet réalisé par [Eden-Be](https://github.com/Eden-Be).
