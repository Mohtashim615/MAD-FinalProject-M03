# Data design

```mermaid
erDiagram
    CUSTOMERS ||--o{ ORDERS : places
    CUSTOMERS {
        int id PK
        text name
        text phone
        real chest
        real waist
        real shoulder
        real sleeve
        real neck
        real shirt_length
        real trouser_length
        real trouser_waist
    }
    ORDERS {
        int id PK
        int customer_id FK
        text garment
        int quantity
        real cloth_meters
        real rate_per_meter
        real stitching_charge
        real advance
        text delivery_date
        text status
    }
    SETTINGS {
        text key PK
        real value
    }
```

Database file: `darzi.db`. Schema version: 1. The database opens in Android's private app storage. The application enforces foreign keys and uses indexes on name, customer order history, status and delivery date. Amount and status constraints provide a second line of defence beyond UI validation.

**Example settings keys:** `cloth_Shalwar Kameez`, `stitch_Shalwar Kameez`. Settings rates apply to new estimates only because individual orders store the actual meters, rate, stitching and advance.

**Order status state machine:** Pending → Ready → Delivered. The app does not permit reverse transitions.

**Refresh:** After a mutation, HomeShell increments a revision number; Home, Customers and Orders query their current data. Settings uses a separate revision to refresh the calculator without losing an entered quantity or rate.
