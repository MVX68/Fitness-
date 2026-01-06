# API Contract - Synchronisation Backend

## 1. Vue d'Ensemble

### 1.1 Architecture API

```
┌─────────────────────────────────────────────────────────────────┐
│                        CLIENT MOBILE                             │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │              SYNC MANAGER                                │    │
│  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────────┐ │    │
│  │  │ Sync Queue  │  │ Conflict    │  │ Retry Manager   │ │    │
│  │  │ Processor   │  │ Resolver    │  │ (Exp Backoff)   │ │    │
│  │  └─────────────┘  └─────────────┘  └─────────────────┘ │    │
│  └─────────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────────┘
                              │
                              │ HTTPS / WebSocket
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                        API GATEWAY                               │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────────────────┐ │
│  │ Auth (JWT)  │  │ Rate Limit  │  │ Request Validation      │ │
│  └─────────────┘  └─────────────┘  └─────────────────────────┘ │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                     BACKEND SERVICES                             │
│  ┌──────────────┐  ┌──────────────┐  ┌────────────────────┐    │
│  │ Sync Service │  │ Analytics    │  │ Notification       │    │
│  │              │  │ Service      │  │ Service            │    │
│  └──────────────┘  └──────────────┘  └────────────────────┘    │
│            │                                                     │
│            ▼                                                     │
│  ┌──────────────────────────────────────────────────────────┐   │
│  │                    PostgreSQL                             │   │
│  └──────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────┘
```

### 1.2 Base URL & Versioning

```
Production:  https://api.fittrack.app/v1
Staging:     https://api-staging.fittrack.app/v1
Development: http://localhost:3000/v1
```

### 1.3 Authentification

**Type:** Bearer Token (JWT)

```http
Authorization: Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
```

**Structure JWT:**
```json
{
  "sub": "user_uuid",
  "email": "user@example.com",
  "iat": 1704067200,
  "exp": 1704153600,
  "device_id": "device_uuid"
}
```

**Refresh Flow:**
```
POST /v1/auth/refresh
{
  "refresh_token": "..."
}

Response 200:
{
  "access_token": "new_jwt",
  "refresh_token": "new_refresh",
  "expires_in": 86400
}
```

---

## 2. Endpoints de Synchronisation

### 2.1 Sync Principal

#### `POST /v1/sync`

Endpoint principal pour la synchronisation bidirectionnelle.

**Request:**
```json
{
  "client_timestamp": 1704067200,
  "device_id": "device_uuid",
  "last_sync_timestamp": 1704060000,
  "changes": [
    {
      "entity_type": "set",
      "operation": "INSERT",
      "entity_id": "set_uuid_1",
      "data": {
        "id": "set_uuid_1",
        "workout_id": "workout_uuid",
        "exercise_id": "squat",
        "set_number": 1,
        "weight": 100,
        "reps": 8,
        "rpe": 8,
        "tags": 0,
        "performed_at": 1704067100,
        "created_at": 1704067100,
        "updated_at": 1704067100
      },
      "client_timestamp": 1704067100
    },
    {
      "entity_type": "workout",
      "operation": "UPDATE",
      "entity_id": "workout_uuid",
      "data": {
        "id": "workout_uuid",
        "status": "finished",
        "finished_at": 1704070000,
        "updated_at": 1704070000
      },
      "client_timestamp": 1704070000
    }
  ]
}
```

**Response 200 - Success:**
```json
{
  "success": true,
  "server_timestamp": 1704070100,
  "processed": {
    "accepted": ["set_uuid_1", "workout_uuid"],
    "rejected": []
  },
  "server_changes": [
    {
      "entity_type": "exercise",
      "operation": "INSERT",
      "entity_id": "new_exercise_uuid",
      "data": {
        "id": "new_exercise_uuid",
        "name": "Hip Thrust",
        "muscle_profile": "{\"glutes\": 1.0}",
        "created_at": 1704065000
      }
    }
  ],
  "conflicts": []
}
```

**Response 200 - With Conflicts:**
```json
{
  "success": true,
  "server_timestamp": 1704070100,
  "processed": {
    "accepted": ["set_uuid_1"],
    "rejected": ["workout_uuid"]
  },
  "server_changes": [],
  "conflicts": [
    {
      "entity_type": "workout",
      "entity_id": "workout_uuid",
      "client_data": {
        "status": "finished",
        "finished_at": 1704070000
      },
      "server_data": {
        "status": "finished",
        "finished_at": 1704069500
      },
      "resolution": "server_wins",
      "reason": "Server version is newer"
    }
  ]
}
```

**Response 401 - Unauthorized:**
```json
{
  "error": "UNAUTHORIZED",
  "message": "Token expired or invalid"
}
```

**Response 429 - Rate Limited:**
```json
{
  "error": "RATE_LIMIT_EXCEEDED",
  "message": "Too many sync requests",
  "retry_after": 60
}
```

---

### 2.2 Sync Delta (Léger)

#### `GET /v1/sync/delta`

Récupère uniquement les changements depuis le dernier sync.

**Query Parameters:**
| Param | Type | Required | Description |
|-------|------|----------|-------------|
| since | integer | Yes | Unix timestamp du dernier sync |
| entities | string | No | Filtrer par type (comma-separated) |
| limit | integer | No | Max items (default: 1000) |

**Request:**
```http
GET /v1/sync/delta?since=1704060000&entities=set,workout&limit=500
```

**Response 200:**
```json
{
  "server_timestamp": 1704070100,
  "has_more": false,
  "changes": [
    {
      "entity_type": "set",
      "operation": "INSERT",
      "entity_id": "set_uuid_from_other_device",
      "data": { ... },
      "server_timestamp": 1704065000
    }
  ],
  "deleted": [
    {
      "entity_type": "set",
      "entity_id": "deleted_set_uuid",
      "deleted_at": 1704068000
    }
  ]
}
```

---

### 2.3 Push Changes Only

#### `POST /v1/sync/push`

Envoie des changements sans attendre les changements serveur.

**Request:**
```json
{
  "device_id": "device_uuid",
  "changes": [
    {
      "entity_type": "set",
      "operation": "INSERT",
      "entity_id": "set_uuid",
      "data": { ... },
      "client_timestamp": 1704067100
    }
  ]
}
```

**Response 202 - Accepted:**
```json
{
  "success": true,
  "queued": 1,
  "processed_at": null
}
```

---

## 3. Endpoints CRUD

### 3.1 Workouts

#### `GET /v1/workouts`

Liste des séances avec pagination.

**Query Parameters:**
| Param | Type | Default | Description |
|-------|------|---------|-------------|
| page | integer | 1 | Numéro de page |
| per_page | integer | 20 | Items par page (max 100) |
| status | string | all | Filter: active, finished, abandoned |
| from_date | string | - | Date début (ISO 8601) |
| to_date | string | - | Date fin (ISO 8601) |
| include | string | - | Relations: sets, exercises |

**Response 200:**
```json
{
  "data": [
    {
      "id": "workout_uuid",
      "name": "Push Day",
      "date": "2024-01-01",
      "status": "finished",
      "started_at": 1704067200,
      "finished_at": 1704074400,
      "duration_mins": 120,
      "total_volume": 15000,
      "total_sets": 24,
      "exercises": [
        {
          "id": "bench_press",
          "name": "Développé Couché",
          "sets_count": 4
        }
      ]
    }
  ],
  "pagination": {
    "current_page": 1,
    "per_page": 20,
    "total_pages": 5,
    "total_items": 98
  }
}
```

#### `GET /v1/workouts/:id`

Détail d'une séance avec toutes les séries.

**Response 200:**
```json
{
  "id": "workout_uuid",
  "name": "Push Day",
  "date": "2024-01-01",
  "status": "finished",
  "started_at": 1704067200,
  "finished_at": 1704074400,
  "bodyweight": 80.5,
  "notes": "Bonne séance, énergie au top",
  "mood": 4,
  "energy_level": 5,
  "duration_mins": 120,
  "total_volume": 15000,
  "total_sets": 24,
  "exercises": [
    {
      "id": "bench_press",
      "name": "Développé Couché",
      "sort_order": 0,
      "sets": [
        {
          "id": "set_uuid_1",
          "set_number": 1,
          "weight": 60,
          "reps": 12,
          "tags": 1,
          "performed_at": 1704067500
        },
        {
          "id": "set_uuid_2",
          "set_number": 2,
          "weight": 100,
          "reps": 8,
          "rpe": 8,
          "tags": 0,
          "performed_at": 1704067800
        }
      ]
    }
  ]
}
```

#### `POST /v1/workouts`

Créer une nouvelle séance.

**Request:**
```json
{
  "name": "Push Day",
  "date": "2024-01-01",
  "template_id": "template_uuid",
  "bodyweight": 80.5
}
```

**Response 201:**
```json
{
  "id": "new_workout_uuid",
  "name": "Push Day",
  "date": "2024-01-01",
  "status": "active",
  "started_at": 1704067200,
  "created_at": 1704067200
}
```

#### `PATCH /v1/workouts/:id`

Mettre à jour une séance.

**Request:**
```json
{
  "status": "finished",
  "finished_at": 1704074400,
  "notes": "Bonne séance"
}
```

**Response 200:**
```json
{
  "id": "workout_uuid",
  "status": "finished",
  "finished_at": 1704074400,
  "updated_at": 1704074400
}
```

#### `DELETE /v1/workouts/:id`

Supprimer une séance (soft delete).

**Response 204:** No Content

---

### 3.2 Sets

#### `POST /v1/workouts/:workout_id/sets`

Ajouter une série à une séance.

**Request:**
```json
{
  "exercise_id": "bench_press",
  "set_number": 1,
  "weight": 100,
  "reps": 8,
  "rpe": 8,
  "tags": 0
}
```

**Response 201:**
```json
{
  "id": "new_set_uuid",
  "workout_id": "workout_uuid",
  "exercise_id": "bench_press",
  "set_number": 1,
  "weight": 100,
  "reps": 8,
  "rpe": 8,
  "tags": 0,
  "volume": 800,
  "performed_at": 1704067500,
  "is_pr": false
}
```

#### `PATCH /v1/sets/:id`

Modifier une série.

**Request:**
```json
{
  "weight": 102.5,
  "reps": 9
}
```

**Response 200:**
```json
{
  "id": "set_uuid",
  "weight": 102.5,
  "reps": 9,
  "volume": 922.5,
  "updated_at": 1704067600,
  "is_pr": true,
  "pr_details": {
    "type": "weight_actual",
    "previous": 100,
    "improvement": 2.5
  }
}
```

#### `DELETE /v1/sets/:id`

Supprimer une série.

**Response 204:** No Content

---

### 3.3 Exercises

#### `GET /v1/exercises`

Liste des exercices disponibles.

**Query Parameters:**
| Param | Type | Description |
|-------|------|-------------|
| search | string | Recherche par nom |
| category | string | compound, isolation, etc. |
| equipment | string | ID de l'équipement |
| muscle | string | ID du groupe musculaire |
| include_custom | boolean | Inclure exercices custom |

**Response 200:**
```json
{
  "data": [
    {
      "id": "bench_press",
      "name": "Développé Couché",
      "name_en": "Bench Press",
      "equipment_id": "barbell",
      "category": "compound",
      "movement_type": "push",
      "muscle_profile": {
        "chest": 1.0,
        "triceps": 0.6,
        "shoulders_front": 0.4
      },
      "is_unilateral": false,
      "default_rest": 180,
      "is_custom": false
    }
  ]
}
```

#### `POST /v1/exercises`

Créer un exercice personnalisé.

**Request:**
```json
{
  "name": "Mon Exercice Custom",
  "equipment_id": "dumbbell",
  "category": "isolation",
  "muscle_profile": {
    "biceps": 1.0
  },
  "is_unilateral": true,
  "default_rest": 60
}
```

**Response 201:**
```json
{
  "id": "custom_exercise_uuid",
  "name": "Mon Exercice Custom",
  "is_custom": true,
  "created_at": 1704067200
}
```

---

### 3.4 Personal Records

#### `GET /v1/personal-records`

Liste des records personnels.

**Query Parameters:**
| Param | Type | Description |
|-------|------|-------------|
| exercise_id | string | Filtrer par exercice |
| record_type | string | weight_1rm, weight_actual, volume_session |

**Response 200:**
```json
{
  "data": [
    {
      "id": "pr_uuid",
      "exercise_id": "bench_press",
      "exercise_name": "Développé Couché",
      "record_type": "weight_1rm",
      "value": 125.5,
      "achieved_at": 1704067200,
      "workout_id": "workout_uuid",
      "set_id": "set_uuid",
      "previous_value": 120,
      "improvement_pct": 4.58
    }
  ]
}
```

---

## 4. Endpoints Analytics

### 4.1 Volume par Muscle

#### `GET /v1/analytics/muscle-volume`

Volume pondéré par groupe musculaire pour heatmap.

**Query Parameters:**
| Param | Type | Default | Description |
|-------|------|---------|-------------|
| period | string | week | week, month, quarter, year |
| start_date | string | - | Date de début |
| end_date | string | - | Date de fin |

**Response 200:**
```json
{
  "period": {
    "start": "2024-01-01",
    "end": "2024-01-07"
  },
  "muscle_groups": [
    {
      "id": "chest",
      "name": "Pectoraux",
      "body_region": "upper",
      "volume": 12500,
      "normalized": 100,
      "intensity": "very_high",
      "sets_count": 16
    },
    {
      "id": "quads",
      "name": "Quadriceps",
      "body_region": "lower",
      "volume": 8000,
      "normalized": 64,
      "intensity": "high",
      "sets_count": 12
    }
  ],
  "total_volume": 45000
}
```

### 4.2 Progression Exercice

#### `GET /v1/analytics/exercise/:id/progression`

Historique de progression d'un exercice.

**Query Parameters:**
| Param | Type | Default | Description |
|-------|------|---------|-------------|
| metric | string | estimated_1rm | estimated_1rm, max_weight, volume |
| period | string | 3months | 1month, 3months, 6months, 1year |
| granularity | string | session | session, week |

**Response 200:**
```json
{
  "exercise_id": "bench_press",
  "exercise_name": "Développé Couché",
  "metric": "estimated_1rm",
  "period": {
    "start": "2023-10-01",
    "end": "2024-01-01"
  },
  "data_points": [
    {
      "date": "2023-10-01",
      "value": 100,
      "workout_id": "workout_uuid_1"
    },
    {
      "date": "2023-10-08",
      "value": 102.5,
      "workout_id": "workout_uuid_2"
    },
    {
      "date": "2023-10-15",
      "value": 105,
      "workout_id": "workout_uuid_3"
    }
  ],
  "statistics": {
    "start_value": 100,
    "end_value": 125,
    "change": 25,
    "change_pct": 25,
    "trend": "increasing",
    "avg_increase_per_week": 2.08
  }
}
```

### 4.3 Résumé Période

#### `GET /v1/analytics/summary`

Résumé statistique d'une période.

**Query Parameters:**
| Param | Type | Default |
|-------|------|---------|
| period | string | week |

**Response 200:**
```json
{
  "period": {
    "start": "2024-01-01",
    "end": "2024-01-07"
  },
  "workouts": {
    "count": 5,
    "total_duration_mins": 300,
    "avg_duration_mins": 60
  },
  "volume": {
    "total": 50000,
    "vs_last_period": 8.5,
    "trend": "up"
  },
  "sets": {
    "total": 120,
    "working_sets": 100,
    "warmup_sets": 20
  },
  "personal_records": {
    "count": 3,
    "exercises": ["bench_press", "squat", "deadlift"]
  },
  "top_exercises": [
    {
      "id": "bench_press",
      "name": "Développé Couché",
      "sets_count": 16,
      "volume": 12000
    }
  ],
  "muscle_balance": {
    "push_pull_ratio": 1.2,
    "upper_lower_ratio": 0.8
  }
}
```

---

## 5. WebSocket Events (Temps Réel)

### 5.1 Connection

```javascript
const ws = new WebSocket('wss://api.fittrack.app/v1/ws');

ws.onopen = () => {
  ws.send(JSON.stringify({
    type: 'auth',
    token: 'jwt_token'
  }));
};
```

### 5.2 Events Server → Client

#### `sync_update`
Notification de nouveaux changements disponibles.
```json
{
  "type": "sync_update",
  "data": {
    "entities_changed": ["set", "workout"],
    "count": 5,
    "from_device": "other_device_uuid"
  }
}
```

#### `pr_achieved`
Notification de record personnel (pour autre appareil connecté).
```json
{
  "type": "pr_achieved",
  "data": {
    "exercise_id": "bench_press",
    "exercise_name": "Développé Couché",
    "record_type": "weight_actual",
    "value": 125,
    "previous_value": 120
  }
}
```

#### `workout_started`
Un autre appareil a démarré une séance.
```json
{
  "type": "workout_started",
  "data": {
    "workout_id": "workout_uuid",
    "device_id": "other_device_uuid"
  }
}
```

### 5.3 Events Client → Server

#### `ping`
Heartbeat pour maintenir la connexion.
```json
{
  "type": "ping"
}
```

#### `subscribe`
S'abonner à des événements spécifiques.
```json
{
  "type": "subscribe",
  "channels": ["workouts", "personal_records"]
}
```

---

## 6. Codes d'Erreur

### 6.1 Structure Erreur Standard

```json
{
  "error": "ERROR_CODE",
  "message": "Description lisible",
  "details": {
    "field": "additional_info"
  },
  "request_id": "req_uuid"
}
```

### 6.2 Codes d'Erreur

| Code | HTTP | Description |
|------|------|-------------|
| `UNAUTHORIZED` | 401 | Token invalide ou expiré |
| `FORBIDDEN` | 403 | Action non autorisée |
| `NOT_FOUND` | 404 | Ressource inexistante |
| `VALIDATION_ERROR` | 422 | Données invalides |
| `CONFLICT` | 409 | Conflit de ressource |
| `RATE_LIMIT_EXCEEDED` | 429 | Trop de requêtes |
| `SYNC_CONFLICT` | 409 | Conflit de sync |
| `INTERNAL_ERROR` | 500 | Erreur serveur |

### 6.3 Exemple Erreur Validation

```json
{
  "error": "VALIDATION_ERROR",
  "message": "Données de la série invalides",
  "details": {
    "errors": [
      {
        "field": "weight",
        "message": "Le poids doit être positif",
        "code": "positive_number"
      },
      {
        "field": "reps",
        "message": "Les reps sont requises",
        "code": "required"
      }
    ]
  }
}
```

---

## 7. Rate Limiting

### 7.1 Limites

| Endpoint | Limite | Fenêtre |
|----------|--------|---------|
| `/v1/sync` | 60 | 1 minute |
| `/v1/sync/push` | 120 | 1 minute |
| `GET /v1/*` | 300 | 1 minute |
| `POST/PATCH/DELETE` | 60 | 1 minute |
| WebSocket messages | 100 | 1 minute |

### 7.2 Headers

```http
X-RateLimit-Limit: 60
X-RateLimit-Remaining: 45
X-RateLimit-Reset: 1704067260
Retry-After: 30
```

---

## 8. Versioning & Deprecation

### 8.1 Stratégie de Version

- Version dans l'URL: `/v1/`, `/v2/`
- Breaking changes = nouvelle version majeure
- Deprecation notice 6 mois avant suppression

### 8.2 Headers de Deprecation

```http
Deprecation: true
Sunset: Sat, 01 Jul 2025 00:00:00 GMT
Link: <https://api.fittrack.app/v2/workouts>; rel="successor-version"
```

---

*API Contract v1.0 - Application Musculation High-Performance*
