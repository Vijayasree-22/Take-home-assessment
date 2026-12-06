const { test, expect } = require('@playwright/test');

/**
 * Parses a "YYYY-MM-DD" string into a local Date object without UTC timezone shifts.
 */
function parseIsoDate(dateStr) {
  const [year, month, day] = dateStr.split('-').map(Number);
  return new Date(year, month - 1, day);
}

/**
 * Calculates how many months `targetDate` is ahead of `baseDate`.
 */
function getMonthDiff(baseDate, targetDate) {
  return (
    (targetDate.getFullYear() - baseDate.getFullYear()) * 12 +
    (targetDate.getMonth() - baseDate.getMonth())
  );
}

/**
 * Builds the accessible gridcell label pattern for react-datepicker,
 * e.g., /^Choose .*, 5 August/i
 */
function getDatepickerCellPattern(date) {
  const monthName = date.toLocaleString('en-US', { month: 'long' });
  const day = date.getDate();
  return new RegExp(`^Choose .*,\\s*0?${day}\\s+${monthName}(?:\\s+\\d{4})?$`, 'i');
}

/**
 * Selects a specific date in a react-datepicker input by clicking "Next Month"
 * the exact number of times needed from the starting month.
 */
async function selectDateInPicker(page, pickerLocator, targetDate, baseDate = new Date()) {
  const clicksNeeded = Math.max(0, getMonthDiff(baseDate, targetDate));

  await pickerLocator.click();
  for (let i = 0; i < clicksNeeded; i++) {
    await page.getByRole('button', { name: 'Next Month' }).click();
  }
  await page.getByRole('gridcell', { name: getDatepickerCellPattern(targetDate) }).click();
}

/**
 * Reusable helper to book a room for given check-in and check-out dates ("YYYY-MM-DD").
 */
async function bookRoomForDates(page, { checkIn, checkOut, guest }) {
  const today = new Date();
  const checkInDate = parseIsoDate(checkIn);
  const checkOutDate = parseIsoDate(checkOut);

  if (checkOutDate <= checkInDate) {
    throw new Error(`checkOut (${checkOut}) must be after checkIn (${checkIn})`);
  }

  await page.goto('https://automationintesting.online/');
  await expect(
    page.getByRole('heading', { name: 'Welcome to Shady Meadows B&B' })
  ).toBeVisible();

  const datePickers = page.locator('.react-datepicker__input-container');

  // Select check-in and check-out dates dynamically
  await selectDateInPicker(page, datePickers.nth(0), checkInDate, today);
  await selectDateInPicker(page, datePickers.nth(1), checkOutDate, today);

  // Check availability and choose room
  await page.getByRole('button', { name: 'Check Availability' }).click();
  await page.getByRole('link', { name: 'Book now' }).nth(1).click();

  // Fill reservation form and confirm
  await page.getByRole('button', { name: 'Reserve Now' }).click();
  await page.getByRole('textbox', { name: 'Firstname' }).fill(guest.firstName);
  await page.getByRole('textbox', { name: 'Lastname' }).fill(guest.lastName);
  await page.getByRole('textbox', { name: 'Email' }).fill(guest.email);
  await page.getByRole('textbox', { name: 'Phone' }).fill(guest.phone);
  await page.getByRole('button', { name: 'Reserve Now' }).click();

  await expect(page.getByText('Booking ConfirmedYour booking')).toBeVisible();
}

test('Book a room for passed check-in and check-out dates', async ({ page }) => {
  // Pass whichever dates you want to book here:
  const bookingInput = {
    checkIn: '2027-08-10',
    checkOut: '2027-08-11',
    guest: {
      firstName: 'ginny',
      lastName: 'mellow',
      email: 'ginny@gmail.com',
      phone: '98989898899',
    },
  };

  await bookRoomForDates(page, bookingInput);
});
