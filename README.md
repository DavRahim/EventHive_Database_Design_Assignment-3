# EventHive Event Ticket Booking System

> **PostgreSQL database project submission.** EventHive models event organizers, attendees, events, and ticket bookings. This README follows the structure of the BookNest demo while using EventHive's own tables, rules, and queries.

## Project Overview

EventHive is a PostgreSQL database project for managing events and ticket reservations. Users can create accounts, organizers can publish events, and users can book tickets for events. The database preserves booking history, tracks available seats, and records the original total paid for each booking.

The project demonstrates relational database design using primary keys, foreign keys, constraints, and three one-to-many relationships. It also includes four SQL reporting queries covering joins, existence checks, filtering, and aggregation.

---

## Design Considerations

- The database contains three tables: `users`, `events`, and `bookings`.
- All three tables use an auto-generated primary key named `id` and required `created_at` and `updated_at` timestamps. An update trigger is needed to refresh `updated_at` whenever a row changes.
- User emails are unique, and passwords are stored as secure hashes rather than plaintext.
- `role` is restricted to `attendee` or `organizer`, with `attendee` as the default. Both roles may book tickets, but organizers may not book their own events.
- Each event belongs to exactly one organizer. Events may share the same title.
- Event capacity (`total_seats`) is positive; `available_seats` starts equal to capacity and remains between zero and capacity, inclusive.
- Ticket prices are nonnegative and stored as `NUMERIC(10,2)`.
- Each booking belongs to one user and one event. A user may book the same event multiple times.
- A booking reserves at least one ticket, initially has `confirmed` status, and may later become `cancelled` while remaining in history.
- Confirmed bookings consume seats. Cancellation restores the reserved seats. Insufficient availability must prevent a booking.
- `total_price` is stored at booking time as ticket quantity multiplied by the price at that moment. Later event price changes do not rewrite old booking totals.
- Roles and statuses use `CHECK` constraints rather than PostgreSQL enum types.
- SQL keywords are uppercase and queries use short table aliases for readability.

> **Implementation note:** Basic constraints can be expressed in `CREATE TABLE`, but cross-table rules and seat changes need additional transaction-safe database logic or application logic. In particular, booking creation and cancellation should update availability atomically to avoid overselling. The supplied report queries do not themselves enforce these rules.

---

## Database Tables

### Users Table

Stores attendees and organizers.

Attributes:

- `id` (`BIGSERIAL`, primary key, auto-generated)
- `name` (`VARCHAR(100)`, required)
- `email` (`VARCHAR(255)`, unique, required)
- `password` (`VARCHAR(255)`, required, hashed)
- `role` (`VARCHAR(20)`, required, `CHECK` for `attendee` / `organizer`, default `attendee`)
- `created_at`, `updated_at` (`TIMESTAMPTZ`, required, default `NOW()`; update timestamp refreshed on changes)

### Events Table

Stores events created by organizers.

Attributes:

- `id` (`BIGSERIAL`, primary key, auto-generated)
- `title` (`VARCHAR(200)`, required; **not unique**)
- `description` (`TEXT`, required)
- `category` (`VARCHAR(100)`, required)
- `date` (`TIMESTAMPTZ`, required; event start date and time)
- `location` (`VARCHAR(200)`, required)
- `total_seats` (`INTEGER`, required, greater than 0)
- `available_seats` (`INTEGER`, required; 0 through `total_seats`, inclusive; initially equals `total_seats`)
- `price` (`NUMERIC(10,2)`, required, at least 0)
- `organizer_id` (`BIGINT`, required, foreign key referencing `users(id)`)
- `created_at`, `updated_at` (`TIMESTAMPTZ`, required)

### Bookings Table

Stores all ticket bookings, including cancelled ones, and connects users to events.

Attributes:

- `id` (`BIGSERIAL`, primary key, auto-generated)
- `event_id` (`BIGINT`, required, foreign key referencing `events(id)`)
- `attendee_id` (`BIGINT`, required, foreign key referencing `users(id)`)
- `tickets_booked` (`INTEGER`, required, greater than 0)
- `total_price` (`NUMERIC(10,2)`, required, at least 0; fixed at booking time)
- `status` (`VARCHAR(10)`, required, `confirmed` or `cancelled`, default `confirmed`)
- `created_at`, `updated_at` (`TIMESTAMPTZ`, required)

There is **no unique constraint on (`event_id`, `attendee_id`)**, because a user can book the same event multiple times.

---

## Table Relationships

| Relationship                | Forward | Reverse | Meaning                                                                                                                                       |
| --------------------------- | :-----: | :-----: | --------------------------------------------------------------------------------------------------------------------------------------------- |
| User → Events (organizes)   |   1:N   |   N:1   | An organizer can run zero or more events. Each event has exactly one organizer.                                                               |
| User → Bookings (makes)     |   1:N   |   N:1   | A user can make zero or more bookings. Each booking belongs to exactly one user.                                                              |
| Event → Bookings (receives) |   1:N   |   N:1   | An event can receive zero or more bookings. Each booking refers to exactly one event.                                                         |
| Users ↔ Events (attendance) |   M:N   |   M:N   | Users can book multiple events and an event can have multiple users. This is implemented **through `bookings`**, not by a direct foreign key. |

The organizer relationship is separate from attendance-related bookings.

---

## ERD

The following Mermaid ERD can be rendered by GitHub or imported into an ERD-compatible diagram tool.

```mermaid
erDiagram
    users ||--o{ events : organizes
    users ||--o{ bookings : makes
    events ||--o{ bookings : receives

    users {
        BIGSERIAL id PK
        VARCHAR name "NOT NULL"
        VARCHAR email UK "NOT NULL"
        VARCHAR password "hashed; NOT NULL"
        VARCHAR role "CHECK attendee/organizer; default attendee"
        TIMESTAMPTZ created_at "NOT NULL; default NOW()"
        TIMESTAMPTZ updated_at "NOT NULL; updated on change"
    }

    events {
        BIGSERIAL id PK
        VARCHAR title "NOT NULL; nonunique"
        TEXT description "NOT NULL"
        VARCHAR category "NOT NULL"
        TIMESTAMPTZ date "NOT NULL"
        VARCHAR location "NOT NULL"
        INTEGER total_seats "NOT NULL; > 0"
        INTEGER available_seats "NOT NULL; 0 to total_seats"
        NUMERIC price "10,2; NOT NULL; >= 0"
        BIGINT organizer_id FK "NOT NULL"
        TIMESTAMPTZ created_at "NOT NULL; default NOW()"
        TIMESTAMPTZ updated_at "NOT NULL; updated on change"
    }

    bookings {
        BIGSERIAL id PK
        BIGINT event_id FK "NOT NULL"
        BIGINT attendee_id FK "NOT NULL"
        INTEGER tickets_booked "NOT NULL; > 0"
        NUMERIC total_price "10,2; NOT NULL; >= 0"
        VARCHAR status "confirmed/cancelled; default confirmed"
        TIMESTAMPTZ created_at "NOT NULL; default NOW()"
        TIMESTAMPTZ updated_at "NOT NULL; updated on change"
    }
```

**Additional rules:** The event must be organized by a user whose `role` is `organizer`; an organizer cannot book their own event; new events start fully available; booking/cancellation adjusts available seats; and `updated_at` refreshes on updates. These rules require enforcement beyond the graphic itself.

---

## `queries.sql` Explanation

The four queries are in [`queries.sql`](queries.sql), in the required order, each labelled with a comment. Their selected column aliases match the exact names requested in the assignment.

### Query 1: INNER JOIN — Booking History

**Requirement:** Show every booking with its id, attendee name, event id and title, ticket count, original booking total, and status. Include cancelled bookings. Sort by booking id ascending.

**Output columns:** `booking_id`, `attendee_name`, `event_id`, `event_title`, `tickets_booked`, `total_price`, `status`.

**Explanation:** Start with `bookings` and `INNER JOIN` with `users` using `attendee_id = users.id` and with `events` using `event_id = events.id`. There is no status filter, so both confirmed and cancelled booking history appears. `ORDER BY b.id ASC` produces the required order.

### Query 2: NOT EXISTS — Events With No Booking History

**Requirement:** List events that have never received a booking, ordered by event id ascending.

**Output columns:** `event_id`, `title`, `category`.

**Explanation:** `NOT EXISTS` checks that no booking row matches the current event. Even a cancelled booking counts as history, so there is no status filter in the subquery. `ORDER BY e.id ASC` puts the smallest event id first.

### Query 3: WHERE — Available Tech Events

**Requirement:** Show tech events with at least one available seat starting at or after the **fixed** cutoff `2027-02-01 09:00:00+06` (Dhaka time). Sort by event date/time, then event id ascending.

**Output columns:** `event_id`, `title`, `available_seats`, `price`.

**Explanation:** `WHERE` combines three conditions with `AND`: `category = 'tech'`, `available_seats > 0`, and `date >= TIMESTAMPTZ '2027-02-01 09:00:00+06'`. The comparison includes events starting exactly at the cutoff. The query does not use `NOW()`, so its boundary remains unchanged regardless of the day it is executed.

### Query 4: GROUP BY and HAVING — Ticket Sales and Revenue

**Requirement:** Report only events with **more than two confirmed bookings**. Include confirmed-booking count, total tickets sold, and revenue; sort by revenue descending, then event id ascending.

**Output columns:** `event_id`, `title`, `confirmed_bookings`, `tickets_sold`, `revenue`.

**Explanation:** `WHERE b.status = 'confirmed'` removes cancelled bookings before aggregation. `GROUP BY e.id, e.title` keeps events with identical titles separate through their ids. `COUNT(b.id)` calculates confirmed bookings, `SUM(b.tickets_booked)` counts sold tickets, and `SUM(b.total_price)` uses the saved booking totals to calculate revenue. `HAVING COUNT(b.id) > 2` removes events with two or fewer confirmed bookings. `ORDER BY revenue DESC, e.id ASC` applies the required tie-breaker.

---

## Key Features

- Three-table relational model with appropriate keys, foreign keys, required fields, defaults, and value checks.
- Separate organizing and booking relationships, with many-to-many attendance represented through bookings.
- Capacity and availability rules designed to prevent overselling when enforced with transaction-safe logic.
- Booking cancellations preserved as history and excluded from confirmed sales totals.
- Original ticket prices reflected in stored booking totals, regardless of later price changes.
- Four reporting queries using `INNER JOIN`, `NOT EXISTS`, `WHERE`, `AND`, `ORDER BY`, `GROUP BY`, `HAVING`, `COUNT`, and `SUM`.

**Validation status:** The queries have been written against the specified EventHive schema. No sample dataset or expected-result rows were supplied for an actual PostgreSQL execution check, so numerical results and test counts are not claimed here.

---

## Viva Video

**Video submission link:** [Add your publicly accessible Google Drive or YouTube (unlisted/public) video link here]

In your video, explain the three tables, keys and relationships, the booking/cancellation rules, and what each of the four SQL queries does.

---

## Conclusion

EventHive shows how an event-ticketing system can be represented by three related PostgreSQL tables. The design distinguishes event organizers from ticket purchasers, keeps cancelled bookings as history, protects the original value of past bookings, and supports reports on booking history, unbooked events, available tech events, and confirmed ticket sales and revenue.
