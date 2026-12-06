const { test, expect } = require('@playwright/test');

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

test('data driven admin login - invalid creds then valid creds', async ({ page }) => {
  const { username: validUsername, password: validPassword } = getAdminCredentials();

  const loginTestData = [
    { username: 'wronguser', password: validPassword, isValid: false },
    { username: validUsername, password: 'wrongpassword', isValid: false },
    { username: '', password: '', isValid: false },
    { username: validUsername, password: validPassword, isValid: true },
  ];

  await page.goto('https://automationintesting.online/');
  await expect(
    page.getByRole('heading', { name: 'Welcome to Shady Meadows B&B' })
  ).toBeVisible();

  await page.getByRole('link', { name: 'Admin', exact: true }).click();

  const usernameInput = page.getByRole('textbox', { name: 'Username' });
  const passwordInput = page.getByRole('textbox', { name: 'Password' });
  const loginButton = page.getByRole('button', { name: 'Login' });

  for (const data of loginTestData) {
    await usernameInput.fill(data.username);
    await passwordInput.fill(data.password);
    await loginButton.click();

    if (data.isValid) {
      await expect(page).toHaveURL(/\/admin\/rooms/);
    } else {
      await expect(page.getByText(/invalid credentials/i).first()).toBeVisible();
    }
  }
});