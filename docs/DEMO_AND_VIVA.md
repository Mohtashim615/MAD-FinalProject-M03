# Darzi Manager — Demo & Viva

## Five-minute demonstration

1. Introduce the problem: local tailors write customer measurements, delivery dates and charges in a paper register, which is easily lost and difficult to search.
2. Launch Darzi Manager. Point out the **Due today**, **Pending**, and **Ready for pickup** cards.
3. Tap **Add customer** and enter sample data:
   - Name: Ali Khan; phone: 03001234567 (fictional example)
   - Chest 40, Waist 36, Shoulder 18, Sleeve 23, Neck 15, Shirt length 40, Trouser length 39, Trouser waist 34 (inches).
4. Go to Calculator: choose Shalwar Kameez, quantity 2, Large size, rate Rs 800/m.
   - (5 + .25) × 2 = 10.50 meters
   - 10.50 × 800 = Rs 8,400 cloth cost
5. Tap Save as order, select Ali Khan, leave stitching at Rs 4,000, enter a Rs 3,000 advance and choose today's date. Save.
   - Total bill Rs 12,400; remaining balance Rs 9,400.
6. Open Pending Orders. Mark the order Ready; switch to Ready; mark it Delivered and confirm. Switch to Delivered. The delivery status does not modify the payment figures.
7. Return Home and verify counts. Open the customer record and view order history. Close/reopen the app to demonstrate local storage.
8. Optionally open Settings and demonstrate changing the rate for future orders.

## Viva questions

| Question | Suggested answer |
| --- | --- |
| Why did you choose this problem? | Local tailors need a simpler way to retrieve measurements, estimate cloth, and manage deliveries without relying on a paper register. |
| Why Flutter? | Flutter offers declarative widgets, a single Dart codebase, fast iteration through hot reload, and Material components. |
| Stateless vs Stateful? | StatelessWidget renders from its inputs; StatefulWidget owns mutable state in a State object. When quantity or rate changes, setState triggers a rebuild so the result updates. |
| Why SQLite? | It provides a structured relational database, local persistence, queries, and transactions without an internet connection. |
| What does async/await do? | The database operations return Futures. Await retrieves the result without blocking the UI. After results arrive, the screen uses setState if it is mounted. |
| What is the relationship between customers and orders? | One-to-many: one customer can have many orders, but each order belongs to exactly one customer. The foreign key enforces this relationship. |
| What happens when a customer is deleted? | The app warns that measurements and history will be removed; SQLite cascades deletion to that customer's orders so no orphaned rows remain. |
| How does order tracking work? | New orders start Pending. They advance to Ready, then Delivered. The guarded update prevents stale taps from repeating a transition. |
| Why no Provider or BLoC? | The application is intentionally small. Local State and setState are sufficient; there is no need to add a complex state-management dependency. |
| How are default rates handled? | Settings stores a key/value pair for each garment's default cloth meters and stitching rate. Missing keys fall back to the specification's defaults. |
| How is the bill calculated? | Meters × cloth rate + stitching. Balance is bill minus advance. The large-size allowance is added per garment, not per order. |
| What validations are included? | Required name, digit-only phone, numeric measurements and prices, positive quantity, no past delivery dates and no advance greater than total. |
| What is a limitation? | Single-device storage; there is no cloud backup. Device loss or app uninstallation can remove the data. |

## Roman Urdu opening (optional)

Assalam-o-Alaikum. Hamara semester project Darzi Manager hai. Local darzi aksar customers ki measurements, orders aur delivery dates register par likhte hain. Is wajah se record dhoondhna mushkil ho sakta hai aur orders ka track kho sakta hai. Hamari application Flutter aur SQLite ki madad se yeh tamam cheezen aik mobile app mein manage karti hai. Isay use karne ke liye internet ya login ki zaroorat nahi hai.
