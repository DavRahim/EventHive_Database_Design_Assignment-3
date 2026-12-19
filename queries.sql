
-- Create user Table
CREATE TABLE users (
  id serial PRIMARY KEY,
  name varchar(100) NOT NULL,
  email varchar(255) UNIQUE NOT NULL,
  password varchar(255) NOT NULL,
  role varchar(20) NOT NULL DEFAULT 'attendee' CHECK (role IN ('attendee', 'organizer')),
  create_at timestamptz NOT NULL DEFAULT NOW(),
  updated_at timestamptz NOT NULL DEFAULT NOW()
)
  
-- insert user Data
INSERT INTO users (id, name, email, password, role)
OVERRIDING SYSTEM VALUE
VALUES
  (1, 'Farah Ahmed', 'farah@example.com', '$2y$10$r.R4w8cxfN2s6DvMXL/Kke7.iLPmUeHWwspXppxKuOI/X97vLWkNq', 'organizer'),
  (2, 'Sami Khan', 'sami@example.com', '$2y$10$llOw4OXGa8o8SyjsPUumwOs5qm1TXhevkuKA5D7v3rxasLuZBF0FG', 'organizer'),
  (3, 'Nadia Islam', 'nadia@example.com', '$2y$10$jwSUz3GemSwvq0VPFLR5O.DdJiA0UXBh5Lq0py/OXz8jVgjm89J42', 'attendee'),
  (4, 'Arif Rahman', 'arif@example.com', '$2y$10$ZsYsdQOoi26dCOge9JzlAOUCD9mt7BKJG45rKSAikeDRw1iJJdO7m', 'attendee'),
  (5, 'Jui Roy', 'jui@example.com', '$2y$10$/0Tos9aGhI5DiD6dbmLFT.9zSxEjQc1LVOSf36gKd19eUXODC7GnS', 'attendee');

  -- Create Event Table
CREATE TABLE events (
  id SERIAL PRIMARY KEY,
  title varchar(255) NOT NULL,
  description text NOT NULL,
  category varchar(100) NOT NULL,
  date timestamptz NOT NULL,
  location varchar(255) NOT NULL,
  total_seats int NOT NULL CHECK (total_seats > 0),
  available_seats int NOT NULL,
  price numeric(10, 2) NOT NULL CHECK (price >= 0),
  organizer_id int NOT NULL REFERENCES users (id),
  created_at timestamptz NOT NULL DEFAULT NOW(),
  updated_at timestamptz NOT NULL DEFAULT NOW(),
  CHECK (
    available_seats >= 0
    AND available_seats <= total_seats
  ),
  CHECK (available_seats <= total_seats)
);

-- Insert Event Data
INSERT INTO events (id, title, description, category, date, location,
                    total_seats, available_seats, price, organizer_id)
OVERRIDING SYSTEM VALUE
VALUES
  (101, 'SQL Bootcamp', 'Practice joins and grouping.', 'tech', '2027-02-12 10:00:00+06', 'Dhaka', 12, 6, 500.00, 1),
  (102, 'Acoustic Night', 'Live acoustic music.', 'music', '2027-02-08 18:00:00+06', 'Dhaka', 10, 5, 800.00, 2),
  (103, 'Git Workshop', 'Learn Git with a team.', 'tech', '2027-02-01 09:00:00+06', 'Online', 20, 20, 0.00, 1),
  (104, 'SQL Bootcamp', 'Explore relational databases.', 'tech', '2027-02-20 10:00:00+06', 'Chattogram', 6, 0, 350.00, 2),
  (105, 'Design Lab', 'Build a design system.', 'workshop', '2027-02-18 15:00:00+06', 'Khulna', 25, 25, 350.00, 1),
  (106, 'Cloud Basics', 'Learn cloud fundamentals.', 'tech', '2027-01-31 14:00:00+06', 'Online', 15, 15, 250.00, 2),
  (107, 'Photo Walk', 'Practice outdoor photography.', 'workshop', '2027-02-14 08:00:00+06', 'Sylhet', 10, 5, 600.00, 2);

-- create booking table
CREATE TABLE bookings (
  id SERIAL PRIMARY KEY,
  event_id int NOT NULL REFERENCES events (id),
  attendee_id int NOT NULL REFERENCES users (id),
  tickets_booked int NOT NULL CHECK (tickets_booked >= 1),
  total_price numeric(10, 2) NOT NULL CHECK (total_price >= 0),
  status varchar(20) NOT NULL DEFAULT 'confirmed' CHECK (status IN ('confirmed', 'cancelled')),
  created_at timestamptz NOT NULL DEFAULT NOW(),
  updated_at timestamptz NOT NULL DEFAULT NOW()
);

-- Insert booking Data
INSERT INTO
  bookings (
    id,
    event_id,
    attendee_id,
    tickets_booked,
    total_price,
    status
  )
OVERRIDING SYSTEM VALUE
VALUES
  (1, 101, 3, 2, 1000.00, 'confirmed'),
  (2, 102, 4, 4, 3200.00, 'confirmed'),
  (3, 101, 2, 1, 500.00, 'confirmed'),
  (4, 104, 3, 1, 300.00, 'confirmed'),
  (5, 102, 3, 1, 800.00, 'cancelled'),
  (6, 101, 5, 3, 1500.00, 'confirmed'),
  (7, 104, 4, 2, 600.00, 'confirmed'),
  (8, 102, 1, 1, 800.00, 'confirmed'),
  (9, 104, 5, 1, 350.00, 'confirmed'),
  (10, 106, 4, 2, 500.00, 'cancelled'),
  (11, 104, 3, 2, 700.00, 'confirmed'),
  (12, 101, 4, 2, 1000.00, 'cancelled'),
  (13, 107, 3, 2, 1200.00, 'confirmed'),
  (14, 107, 5, 2, 1200.00, 'confirmed'),
  (15, 107, 1, 1, 600.00, 'confirmed');


-- Query 1: Booking history (including cancelled bookings)
SELECT
  b.id AS booking_id,
  u.name AS attendee_name,
  e.id AS event_id,
  e.title AS event_title,
  b.tickets_booked AS tickets_booked,
  b.total_price AS total_price,
  b.status AS status
FROM
  bookings AS b
  INNER JOIN users AS u ON b.attendee_id = u.id
  INNER JOIN events AS e ON b.event_id = e.id
ORDER BY
  b.id ASC;


-- Query 2: Events with no booking history (cancelled bookings still count)
SELECT
  e.id AS event_id,
  e.title AS title,
  e.category AS category
FROM
  events AS e
WHERE
  NOT EXISTS (
    SELECT
      1
    FROM
      bookings AS b
    WHERE
      b.event_id = e.id
  )
ORDER BY
  e.id ASC;

  -- Query 3: Available tech events at or after the fixed Dhaka cutoff
SELECT
  e.id AS event_id,
  e.title AS title,
  e.available_seats AS available_seats,
  e.price AS price
FROM
  events AS e
WHERE
  e.category = 'tech'
  AND e.available_seats > 0
  AND e.date >= timestamptz '2027-02-01 09:00:00+06'
ORDER BY
  e.date ASC,
  e.id ASC;


-- Query 4: Confirmed ticket sales and revenue for events with > 2 confirmed bookings
SELECT
  e.id AS event_id,
  e.title AS title,
  COUNT(b.id) AS confirmed_bookings,
  SUM(b.tickets_booked) AS tickets_sold,
  SUM(b.total_price) AS revenue
FROM
  events AS e
  INNER JOIN bookings AS b ON b.event_id = e.id
WHERE
  b.status = 'confirmed'
GROUP BY
  e.id,
  e.title
HAVING
  COUNT(b.id) > 2
ORDER BY
  revenue DESC,
  e.id ASC;