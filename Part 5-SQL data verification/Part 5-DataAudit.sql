-- ============================================================================
-- SHADY MEADOWS B&B - POSTGRESQL DATA AUDIT QUERIES & FINDINGS
-- Organized by table with audit queries, observed outputs, likely causes,
-- and recommended database constraints/checks (SQL queries preserved verbatim).
-- ============================================================================


-- ----------------------------------------------------------------------------
-- TABLE: rooms
-- ----------------------------------------------------------------------------

-- [rooms.1] Duplicate room_number Across Different Room Records
-- Output: room_number = '101', cnt = 2, room_ids = '1, 6', room_types = 'Single, Double'
-- Application bug: Admin/staff room-creation or editing logic didn't check for existing room_number values before inserting a new room record.
-- Database fix: Add a UNIQUE constraint on room_number (ALTER TABLE rooms ADD CONSTRAINT uq_rooms_room_number UNIQUE (room_number);).
SELECT room_number,
       COUNT(*) AS cnt,
       STRING_AGG(id::text, ', ' ORDER BY id) AS room_ids,
       STRING_AGG(room_type, ', ' ORDER BY id) AS room_types
FROM rooms
GROUP BY room_number
HAVING COUNT(*) > 1;

-- [rooms.2] Nightly Rate Outside (1, 1000) or NULL
-- Output: All 7 rooms are flagged—Room 5 (Suite) has NULL, Room 7 (Single) has 0, and Rooms 1 (2500), 2 (4000), 3 (3800), 4 (6500), and 6 (4000) are all >= 1000.
-- Application behaviour: The application has validation enforcing price_per_night > 1 AND price_per_night < 1000 when creating or updating room rates.
-- Database fix: Enforce NOT NULL along with a range CHECK constraint:
--   ALTER TABLE rooms
--   ALTER COLUMN price_per_night SET NOT NULL,
--   ADD CONSTRAINT chk_rooms_price_range
--   CHECK (price_per_night > 1 AND price_per_night < 1000);
SELECT id, room_number, room_type, price_per_night
FROM rooms
WHERE price_per_night IS NULL
   OR price_per_night <= 1
   OR price_per_night >= 1000
ORDER BY id;


-- ----------------------------------------------------------------------------
-- TABLE: guests
-- ----------------------------------------------------------------------------

-- [guests.1] Malformed Email Address Missing @ and Domain
-- Output: Guest 5 (Fatima Khan) has email = 'fatima.khanexample.com'.
-- Application behaviour: The main UI form properly shows an error when @ is missing, so this invalid row likely entered through a secondary write path (such as seed/test data, a bulk import, or an API/admin endpoint) that skipped that check, or a validation edge case wasn't covered across all entry points.
-- Database fix: Add a CHECK constraint on guests.email (CHECK (email ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$')) and ensure all write paths share the same validation so invalid emails cannot be stored regardless of how data is inserted.
SELECT id, firstname, lastname, email
FROM guests
WHERE email IS NULL OR email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$';


-- ----------------------------------------------------------------------------
-- TABLE: bookings
-- ----------------------------------------------------------------------------

-- [bookings.1] Invalid Stay Dates (checkout <= checkin)
-- Output: Booking 3 has checkin = '2026-03-05', checkout = '2026-03-03' (checkout < checkin); Booking 4 has checkin = '2026-03-20', checkout = '2026-03-20' (checkout = checkin, zero nights).
-- Root cause in test/seed SQL: Faulty INSERT statements in the SQL test/seed script populated invalid stay dates (checkout before or equal to checkin) rather than a live application bug.
-- Application behaviour: The booking flow lets users select invalid or past stay dates without inline validation, and then crashes with a reload error when submitting to the payment page instead of rejecting invalid dates cleanly before payment.
-- Database fix: Add a CHECK constraint requiring checkout > checkin (ALTER TABLE bookings ADD CONSTRAINT chk_bookings_dates CHECK (checkout > checkin);) so invalid stay dates are rejected when loading or writing data to the database.
SELECT id, room_id, guest_id, checkin, checkout, status
FROM bookings
WHERE checkout <= checkin;

-- [bookings.2] Orphaned room_id (room_id = 9 Missing in rooms)
-- Output: Booking 6 references room_id = 9.
-- Application bug that could have caused it: Booking API inserted a reservation without verifying room_id existed in rooms (or allowed deleting a room referenced by a booking).
-- Database constraint/check: Add a foreign key (FOREIGN KEY (room_id) REFERENCES rooms(id)).
SELECT b.id AS booking_id, b.room_id, b.status
FROM bookings b
LEFT JOIN rooms r ON b.room_id = r.id
WHERE r.id IS NULL;

-- [bookings.3] Orphaned guest_id (guest_id = 42 Missing in guests)
-- Output: Booking 7 references guest_id = 42.
-- Application bug that could have caused it: Booking logic accepted an unverified guest_id without checking guests.
-- Database constraint/check: Add a foreign key (FOREIGN KEY (guest_id) REFERENCES guests(id)).
SELECT b.id AS booking_id, b.guest_id, b.status
FROM bookings b
LEFT JOIN guests g ON b.guest_id = g.id
WHERE g.id IS NULL;

-- [bookings.4] Overlapping Confirmed Bookings on the Same Room
-- Output: Bookings 1 (2026-03-10 to 2026-03-14) and 2 (2026-03-12 to 2026-03-15) both confirm room_id = 1 across overlapping nights.
-- Application bug that could have caused it: Availability check lacked locking or ran before a concurrent booking committed, allowing two confirmed bookings on the same room and dates.
-- Database constraint/check: In PostgreSQL, add an EXCLUDE USING gist constraint on room_id WITH = and daterange(checkin, checkout, '[)') for confirmed bookings.
SELECT b1.id AS booking_1,
       b2.id AS booking_2,
       b1.room_id,
       b1.checkin AS c1_in,
       b1.checkout AS c1_out,
       b2.checkin AS c2_in,
       b2.checkout AS c2_out
FROM bookings b1
JOIN bookings b2
  ON b1.room_id = b2.room_id
 AND b1.id < b2.id
WHERE LOWER(b1.status) = 'confirmed'
  AND LOWER(b2.status) = 'confirmed'
  AND b1.checkin < b2.checkout
  AND b1.checkout > b2.checkin;

-- [bookings.5] Booking created_at After checkin
-- Output: Booking 5 has checkin = '2026-02-10' and created_at = '2026-02-20 12:00:00'.
-- Application bug that could have caused it: Booking endpoint allowed backdated checkin dates earlier than the current creation timestamp.
-- Database constraint/check: Validate created_at::date <= checkin (or use a trigger/check if historical entries are prohibited).
SELECT id, room_id, guest_id, checkin, created_at
FROM bookings
WHERE created_at::date > checkin;


-- ----------------------------------------------------------------------------
-- TABLE: payments
-- ----------------------------------------------------------------------------

-- [payments.1] Orphaned booking_id (booking_id = 15 Missing in bookings)
-- Output: Payment 7 (amount = 4000, status = 'captured') references booking_id = 15.
-- Application bug that could have caused it: Payment handler recorded a payment without confirming booking_id existed in bookings.
-- Database constraint/check: Add a foreign key (FOREIGN KEY (booking_id) REFERENCES bookings(id)).
SELECT p.id AS payment_id, p.booking_id, p.amount, p.status
FROM payments p
LEFT JOIN bookings b ON p.booking_id = b.id
WHERE b.id IS NULL;

-- [payments.2] Duplicate Payment Rows (payment_ids = 2, 3)
-- Output: booking_id = 2, amount = 7500, kind = 'charge', status = 'captured', paid_at = '2026-02-03 11:31:00' appears twice (2 and 3).
-- Application bug that could have caused it: Retry or duplicate webhook/request handling inserted the same payment twice without deduplication/idempotency.
-- Database constraint/check: Add a UNIQUE constraint on an idempotency/gateway transaction ID (or composite key where appropriate).
SELECT booking_id,
       amount,
       kind,
       status,
       paid_at,
       COUNT(*) AS cnt,
       STRING_AGG(id::text, ', ' ORDER BY id) AS payment_ids
FROM payments
GROUP BY booking_id, amount, kind, status, paid_at
HAVING COUNT(*) > 1;

-- [payments.3] Captured Payment on a Cancelled Booking
-- Output: Payment 6 (amount = 7600, status = 'captured') links to Booking 9 (status = 'cancelled').
-- Application bug that could have caused it: Booking cancellation updated bookings.status without reversing/refunding the captured payment.
-- Database constraint/check: Wrap booking cancellation and payment/refund state updates inside a single transaction (and enforce state consistency via app/trigger logic).
SELECT p.id AS payment_id,
       p.booking_id,
       p.amount,
       p.status AS payment_status,
       b.status AS booking_status
FROM payments p
JOIN bookings b ON p.booking_id = b.id
WHERE LOWER(b.status) = 'cancelled'
  AND p.status = 'captured';

-- [payments.4] Captured Charge Totals Not Matching bookings.totalprice
-- Output: Bookings 2 (7500 vs 15000), 3 (8000 vs 0), 4 (3800 vs 0), 7 (12000 vs 0), 8 (21000 vs 25000), 10 (8000 vs 0), and 11 (4000 vs 0).
-- Application bug that could have caused it: Booking confirmation or payment charging did not verify payment amount against totalprice or require a captured payment before confirming.
-- Database constraint/check: Enforce state transitions transactionally and run reconciliation checks/constraints comparing bookings.totalprice against settled charges.
SELECT b.id AS booking_id,
       b.totalprice,
       b.status AS booking_status,
       COALESCE(SUM(CASE WHEN p.status = 'captured' AND p.kind = 'charge' THEN p.amount ELSE 0 END), 0) AS captured_charges
FROM bookings b
LEFT JOIN payments p ON b.id = p.booking_id
GROUP BY b.id, b.totalprice, b.status
HAVING b.totalprice <> COALESCE(SUM(CASE WHEN p.status = 'captured' AND p.kind = 'charge' THEN p.amount ELSE 0 END), 0);


-- ----------------------------------------------------------------------------
-- TABLE: messages
-- ----------------------------------------------------------------------------

-- [messages.1] Orphaned guest_id (guest_id = 99 Missing in guests)
-- Output: Message 3 (subject = 'Refund request') has guest_id = 99.
-- Application bug that could have caused it: Message creation did not validate guest_id against guests.
-- Database constraint/check: Add a foreign key (FOREIGN KEY (guest_id) REFERENCES guests(id)).
SELECT m.id AS message_id, m.guest_id, m.subject
FROM messages m
LEFT JOIN guests g ON m.guest_id = g.id
WHERE g.id IS NULL;