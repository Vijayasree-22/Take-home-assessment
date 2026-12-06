# Bug report: write your most serious data problem as a bug report for a developer, withthe query and its output as evidence.
# Bug Report: Inverted Booking Date Ranges (`checkout` Earlier Than `checkin`) Stored Without Validation

* **Bug ID:** BUG-DATA-001
* **Summary / Title:** Database and API allow bookings where checkout date is earlier than checkin date (`checkout` earlier than `checkin`)
* **Severity:** High
* **Priority:** High
* **Component / Layer:** Backend API (`POST /booking`, `PUT /booking/:id`) & Database (`bookings` table)
* **Environment:** PostgreSQL Database & Restful-Booker API (`https://restful-booker.herokuapp.com/booking`)

## Description

The system lacks both application-level date validation and database-level `CHECK` constraints to enforce chronological booking ranges. As a result, bookings with a `checkout` date earlier than the `checkin` date are accepted and persisted in the `bookings` table, leading to corrupted stay durations (negative nights), inaccurate billing/pricing calculations, and broken availability/calendar filtering.

## Steps to Reproduce

1. Connect to the PostgreSQL database and inspect the `bookings` table for records where `checkout` is earlier than `checkin`.
2. Alternatively, submit a `POST` request to `/booking` with `checkin` set after `checkout` (for example, `"checkin": "2026-12-20"`, `"checkout": "2026-12-15"`).
3. Observe that the record is accepted with `200 OK` and persisted without any validation error.

## Expected Result

* Both the API and database should enforce `checkout` after `checkin` (or `checkout` on or after `checkin` depending on business rules).
* Any booking request with `checkout` earlier than `checkin` should be rejected by the API with HTTP `400 Bad Request` (for example, `"Checkout date must be after checkin date"`), and backed by a database constraint (`CHECK (checkout > checkin)`).

## Actual Result

* The API accepts inverted date ranges with `200 OK` and saves them to the database.
* Existing records in the `bookings` table contain `checkout` dates strictly earlier than their corresponding `checkin` dates.

## Evidence (SQL Query & Output)

### Query Executed

```sql
SELECT *
FROM bookings
WHERE checkout < checkin;
```

### Query Output

| id | room_id | guest_id | checkin | checkout | totalprice | depositpaid | status | created_at |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 3 | 2 | 3 | 2026-03-05 | 2026-03-03 | 8000 | f | confirmed | 2026-02-04 09:15:00 |