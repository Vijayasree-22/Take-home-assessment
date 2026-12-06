const { test, expect } = require('@playwright/test');

const SUPPORTED_ROOM_TYPES = ['Single', 'Double', 'Twin', 'Family', 'Suite'];
const ALL_FEATURES = ['WiFi', 'Refreshments', 'TV', 'Safe', 'Radio', 'Views'];

function getAdminCredentials() {
  const username = process.env.ADMIN_USERNAME;
  const password = process.env.ADMIN_PASSWORD;

  if (!username || !password) {
    throw new Error(
      'Missing ADMIN_USERNAME or ADMIN_PASSWORD environment variables.'
    );
  }

  return { username, password };
}

/**
 * Builds dynamic room configuration objects for each room type without hardcoding.
 */
function buildRoomConfig(roomType, index, baseNumber) {
  return {
    roomName: String(baseNumber + index),
    type: roomType,
    accessible: index % 2 === 0,
    price: String(100 + index * 50),
    features: ['WiFi', 'TV', 'Safe'],
  };
}

/**
 * Locates the created room row by room number and verifies all fields
 * along with visibility of the row's remove/cancel control (.roomDelete).
 */
async function verifyCreatedRoomRow(page, room) {
  const roomNameStr = String(room.roomName);
  const accessibleStr = String(Boolean(room.accessible));
  const priceStr = String(room.price);

  const roomRow = page
    .locator('[data-testid="roomlisting"]')
    .filter({ has: page.locator(`#roomName${roomNameStr}`) });

  await expect(roomRow).toBeVisible();
  await expect(roomRow.locator(`#roomName${roomNameStr}`)).toHaveText(roomNameStr);
  await expect(roomRow.locator(`#type${room.type}`)).toHaveText(room.type);
  await expect(roomRow.locator(`#accessible${accessibleStr}`)).toHaveText(accessibleStr);
  await expect(roomRow.locator(`#roomPrice${priceStr}`)).toHaveText(priceStr);

  const detailsLocator = roomRow.locator('[id^="details"]');
  await expect(detailsLocator).toBeVisible();

  for (const feature of room.features || []) {
    await expect(detailsLocator).toContainText(feature);
  }

  const cancelOrDeleteBtn = roomRow.locator('.roomDelete');
  await expect(cancelOrDeleteBtn).toBeVisible();
}

/**
 * Fills and submits the room creation form on /admin/rooms, then verifies the row.
 */
async function createAndVerifyRoom(page, room) {
  await page.getByTestId('roomName').fill(String(room.roomName));
  await page.locator('#type').selectOption(room.type);
  await page.locator('#accessible').selectOption(String(Boolean(room.accessible)));
  await page.locator('#roomPrice').fill(String(room.price));

  for (const feature of ALL_FEATURES) {
    const checkbox = page.getByRole('checkbox', { name: feature });
    const shouldCheck = Array.isArray(room.features) && room.features.includes(feature);
    if (shouldCheck) {
      await checkbox.check();
    } else {
      await checkbox.uncheck();
    }
  }

  await page.getByRole('button', { name: 'Create' }).click();
  await verifyCreatedRoomRow(page, room);
}

test('Admin can create rooms across supported room types and verify row details', async ({ page }) => {
  const { username, password } = getAdminCredentials();
  const baseRoomNumber = Math.floor(Math.random() * 700) + 200;

  // Pass custom room objects here if you want explicit values per room:
  const roomsToCreate = SUPPORTED_ROOM_TYPES.map((roomType, idx) =>
    buildRoomConfig(roomType, idx, baseRoomNumber)
  );

  await page.goto('https://automationintesting.online/');
  await expect(
    page.getByRole('heading', { name: 'Welcome to Shady Meadows B&B' })
  ).toBeVisible();

  // Admin login using environment variables
  await page.getByRole('link', { name: 'Admin', exact: true }).click();
  await page.getByRole('textbox', { name: 'Username' }).fill(username);
  await page.getByRole('textbox', { name: 'Password' }).fill(password);
  await page.getByRole('button', { name: 'Login' }).click();
  await expect(page).toHaveURL(/\/admin\/rooms/);

  // Create and verify every room in the list
  for (const room of roomsToCreate) {
    await createAndVerifyRoom(page, room);
  }
});