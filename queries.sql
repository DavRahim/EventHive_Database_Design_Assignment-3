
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
INSERT INTO
  users (name, email, password, role)
VALUES
  (
    'Farah Ahmed',
    'farah@example.com',
    'hashed_password_1',
    'organizer'
  ),
  (
    'Sami Khan',
    'sami@example.com',
    'hashed_password_2',
    'organizer'
  ),
  (
    'Nadia Islam',
    'nadia@example.com',
    'hashed_password_3',
    'attendee'
  ),
  (
    'Arif Rahman',
    'arif@example.com',
    'hashed_password_4',
    'attendee'
  ),
  (
    'Jui Roy',
    'jui@example.com',
    'hashed_password_5',
    'attendee'
  );