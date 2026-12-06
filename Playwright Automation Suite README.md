# Playwright Automation Suite (`QA-Assesment`)

Automated end-to-end tests for **Shady Meadows B\&B** (`https://automationintesting.online/`) built with **Playwright** and JavaScript.

## Prerequisites

- **Node.js** (LTS recommended) and `npm`  
- **Admin credentials** configured as environment variables:  
  - `ADMIN_USERNAME`  
  - `ADMIN_PASSWORD`

## Installation

Install project dependencies and Playwright browser binaries:

```sh
npm install
npx playwright install
```

Set the required environment variables before running tests:

```sh
# Windows (PowerShell)
$env:ADMIN_USERNAME="your_username"
$env:ADMIN_PASSWORD="your_password"

# Windows (Command Prompt)
set ADMIN_USERNAME=your_username
set ADMIN_PASSWORD=your_password

# macOS / Linux
export ADMIN_USERNAME=your_username
export ADMIN_PASSWORD=your_password
```

## Running the Tests

```sh
# Run all tests headless
npx playwright test

# Run tests with visible browser
npx playwright test --headed

# View HTML test report
npx playwright show-report
```

## Automated Test Cases Covered

1. **Data-Driven Admin Login (`invalid creds then valid creds`)**

   - Tests invalid username, invalid password, empty credentials, and valid admin credentials from environment variables.  
   - Verifies `"Invalid credentials"` error feedback on failed attempts and redirection to `/admin/rooms` upon valid login.  
2. **Room Booking by Date Range (`Book a room for passed check-in and check-out dates`)**

   - Dynamically navigates the `react-datepicker` calendar to select check-in and check-out dates without UTC timezone drift.  
   - Checks availability, selects a room, submits guest details, and verifies the `"Booking Confirmed"` confirmation state.  
3. **Admin Room Creation & Row Verification (`Admin can create rooms across supported room types and verify row details`)**

   - Signs into the admin portal and creates rooms across all supported room types (`Single`, `Double`, `Twin`, `Family`, `Suite`) using randomized room numbers.  
   - Validates rendered room number, type, accessibility flag, price, selected features (`WiFi`, `TV`, `Safe`), and row delete/remove controls.