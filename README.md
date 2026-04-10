# Présence Étudiants — projet full-stack

Application de gestion des présences : **FastAPI + PostgreSQL** (backend), **Flutter** (mobile/web/desktop).

Les comptes de démonstration utilisent des adresses **@gmail.com** (voir section Base de données).

---

## Prérequis à installer sur votre PC

| Outil | Rôle |
|--------|------|
| **PostgreSQL** 14+ | Base de données |
| **Python** 3.11+ | Backend FastAPI |
| **Flutter** 3.38+ | Application mobile / desktop / web |

Vérifiez que le service **PostgreSQL** est démarré (Services Windows → « postgresql »).

---

## Étape 1 — Créer la base et les tables

Ouvrez **PowerShell** ou **cmd** (adaptez le chemin si votre utilisateur PostgreSQL ou le mot de passe diffère).

```powershell
# Créer la base (une seule fois)
createdb -U postgres presence_etudiant
```

Si `createdb` n’est pas reconnu, utilisez **pgAdmin** : clic droit « Databases » → Create → Database → nom : `presence_etudiant`.

Puis exécutez les scripts SQL **dans l’ordre** (depuis la racine du projet `presence_etudiant_app`) :

```powershell
cd C:\Users\HP\presence_etudiant_app

psql -U postgres -d presence_etudiant -f database\init.sql
psql -U postgres -d presence_etudiant -f database\seed.sql
```

- **`init.sql`** : crée les tables, l’enum des statuts de présence, la table `utilisateur` pour le login JWT.  
- **`seed.sql`** : insère filières, modules, professeurs, étudiants, séances, présences, et le **compte administrateur**.

### Compte administrateur (connexion à l’app)

| Champ | Valeur |
|--------|--------|
| **Email** | `admin@gmail.com` |
| **Mot de passe** | `Admin123!` |

Les professeurs d’exemple ont aussi des emails **@gmail.com** dans les données seed.

### Si la base existait déjà avec l’ancien email

```sql
UPDATE utilisateur SET email = 'admin@gmail.com' WHERE email = 'admin@ecole.fr';
```

(Puis mettez à jour manuellement les emails des professeurs si besoin.)

### Réinitialiser complètement la base (tout effacer et tout recréer)

```powershell
psql -U postgres -c "DROP DATABASE IF EXISTS presence_etudiant;"
createdb -U postgres presence_etudiant
psql -U postgres -d presence_etudiant -f database\init.sql
psql -U postgres -d presence_etudiant -f database\seed.sql
```

---

## Étape 2 — Configurer et lancer le backend (API)

```powershell
cd C:\Users\HP\presence_etudiant_app\backend

python -m venv .venv
.\.venv\Scripts\activate
pip install -r requirements.txt
```

Créez ou modifiez le fichier **`.env`** à côté de `requirements.txt` avec **votre** mot de passe PostgreSQL :

```env
DATABASE_URL=postgresql://postgres:VOTRE_MOT_DE_PASSE@localhost:5432/presence_etudiant
SECRET_KEY=une-cle-longue-et-secrete-changez-moi
ALGORITHM=HS256
ACCESS_TOKEN_EXPIRE_MINUTES=1440
CORS_ORIGINS=http://127.0.0.1:8000,http://localhost:8000,http://127.0.0.1,http://localhost
```

Lancez l’API :

```powershell
$env:PYTHONPATH="C:\Users\HP\presence_etudiant_app\backend"
uvicorn app.main:app --reload --host 127.0.0.1 --port 8000
```

Vérifications :

- Navigateur : http://127.0.0.1:8000/docs (Swagger)  
- Santé : http://127.0.0.1:8000/health → doit afficher `{"status":"ok"}`

Laissez cette fenêtre ouverte tant que vous utilisez l’application.

---

## Étape 3 — Lancer l’application Flutter

Nouveau terminal :

```powershell
cd C:\Users\HP\presence_etudiant_app\presence_flutter
flutter pub get
flutter run -d windows
```

*(Remplacez `-d windows` par `-d chrome` pour le web, ou `-d edge`, selon `flutter devices`.)*

- L’API est attendue par défaut sur **`http://127.0.0.1:8000`** (`lib/core/constants/api_constants.dart`).  
- **Émulateur Android** : lancez avec  
  `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000`  
  (car `127.0.0.1` dans l’émulateur ne pointe pas vers votre PC).

À l’écran de connexion, utilisez **`admin@gmail.com`** / **`Admin123!`**.

---

## Dépannage rapide

| Problème | Piste |
|----------|--------|
| **HTTP 500 au login** (écran rouge Dio) | Presque toujours : **PostgreSQL inaccessible** ou **mauvais mot de passe** dans `backend\.env` → `DATABASE_URL`. Le mot de passe après `postgres:` doit être **exactement** celui de l’utilisateur PostgreSQL Windows (souvent pas `postgres` si vous l’avez changé à l’installation). Corrigez `.env`, **redémarrez uvicorn**, réessayez. |
| Erreur psql / connexion refusée | Service PostgreSQL arrêté ou mauvais `-U` / mot de passe. |
| Backend : erreur au premier appel API liée à la DB | `DATABASE_URL` dans `.env` incorrecte ; base `presence_etudiant` absente ou scripts non exécutés. |
| Flutter : échec connexion / timeout | API non lancée ; mauvaise URL (émulateur Android → `10.0.2.2`). |
| Login refusé (401) | Vérifier que `seed.sql` a bien été exécuté ; email **`admin@gmail.com`** et mot de passe **`Admin123!`**. |

**Tester le mot de passe PostgreSQL** (PowerShell) :

```powershell
psql -U postgres -h localhost -d postgres -c "SELECT 1"
```

Si la commande demande un mot de passe et que le refus persiste, mettez le **même** mot de passe dans `DATABASE_URL` du fichier `backend\.env`.

---

## Structure du dépôt

- `database/` — `init.sql`, `seed.sql`
- `backend/app/` — FastAPI, SQLAlchemy, JWT
- `presence_flutter/lib/` — Flutter (Riverpod, GoRouter, Dio)
