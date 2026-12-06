# Take-home-assessment
QA Engineer take-home assessment for Shady Meadows B&amp;B (automationintesting.online) and Restful-Booker API — covering product risk analysis, exploratory testing charters, SQL data integrity audits, API/documentation validation, bug reports, test strategy, and Playwright E2E automation.
# Shady Meadows B&B — QA Engineer Take-Home Assessment

## Index

* **Part 1: Product Brief** — Product overview, guest/inquirer/admin personas, core workflows, top business & guest risks, QA assumptions, and Product Owner questions.
* **Part 2: Exploratory Testing** — Session-based charters across Admin CRUD/sync, guest availability & booking edge cases, global navigation, empty states, and DevTools network inspection.
* **Part 3 / Data Audit (SQL)** — Schema and query checks across `rooms`, `guests`, `bookings`, and `payments` covering date ranges, pricing, referential integrity, and overlap rules.
* **Part 4: API & Contract Testing** — Restful-Booker authentication (`POST /auth`, Cookie vs. Basic Auth), UI-vs-API booking comparison (`POST /ui-api/booking`), and API-vs-documentation discrepancies with request/response evidence.
* **Part 6: Bug Reports** — Eight categorized defects across UI/UX, state sync, data integrity, and API validation, complete with reproduction steps, expected/actual results, severity/priority, and evidence.
* **Part 7: Test Strategy & Improvements** — Test pyramid split, smoke/regression suites, release checklist, shared/resetting test environment practices, top quality metrics, and prioritised product/test improvements.
* **Playwright Automation** — Automated browser test suite and `README` covering guest booking, contact form submission/validation, and environment-variable-driven Admin login.

## Scope

This assessment evaluates end-to-end Quality Assurance across **Shady Meadows B&B** (`https://automationintesting.online`) and the **Restful-Booker** API (`https://restful-booker.herokuapp.com`), including:

* Public storefront browsing, availability checks, room booking flows, contact form submissions, navigation/footer links, and empty states.
* Authenticated Admin portal (`/#/admin`) workflows covering room creation/deletion, Reporting calendar navigation, Messages, and Branding updates.
* API authentication, payload variations, documentation-vs-behavior checks, SQL data integrity checks, and Playwright UI test automation.
* Out of scope: live payment gateway processing, load/stress performance testing, and external map tile internals.

## Environment Tested

* **Web Application:** Shady Meadows B&B (`https://automationintesting.online` and `/#/admin`)
* **API Under Test:** Restful-Booker (`https://restful-booker.herokuapp.com`) and Shady Meadows UI API (`/ui-api/*`)
* **Browser & Tooling:** Google Chrome with DevTools (`Fetch`/`XHR` Network inspection), Postman, SQL (`PostgreSQL` audit queries), and Node.js / Playwright (`@playwright/test`) on Windows (Visual Studio Code)

## Video Walkthrough / Recording

* **Video Link:** `[Add your video recording URL here, e.g., https://drive.google.com/... or https://loom.com/...]` *(Replace placeholder with your uploaded recording link before final submission.)*

## AI Assistance & Verification Note

AI was used to help organize notes, format Markdown tables/code blocks, and draft test structure from raw session findings. Every claim, API request/response, SQL query, bug report, and Playwright test was manually verified against live application behavior, DevTools/Postman outputs, and local test runs. Any placeholder links or environment-specific details were reviewed before inclusion.
