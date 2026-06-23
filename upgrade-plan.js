// One-off script: upgrade a workspace to the 'pro' plan by owner email.
// Run on Heroku with:  heroku run "node upgrade-plan.js your-admin-email@example.com" -a your-stellarsync-pro
import { Pool } from 'pg';

const email = process.argv[2];
if (!email) {
  console.error('Usage: node upgrade-plan.js <owner-email>');
  process.exit(1);
}

const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  ssl: { rejectUnauthorized: false },
});

(async () => {
  try {
    const result = await pool.query(
      `UPDATE workspaces
       SET plan = 'pro',
           seats_limit = 1,
           stores_limit = 3,
           social_accounts_limit = 5,
           posts_limit = 120
       WHERE owner_id = (SELECT id FROM users WHERE email = $1)
       RETURNING id, name, plan`,
      [email]
    );

    if (!result.rowCount) {
      console.log('No workspace found for email:', email);
    } else {
      console.log('Updated workspace(s):', result.rows);
    }

    const stale = await pool.query(
      `SELECT id, platform, account_name, status, created_at FROM social_accounts
       WHERE workspace_id IN (SELECT id FROM workspaces WHERE owner_id = (SELECT id FROM users WHERE email = $1))`,
      [email]
    );
    console.log('Existing social_accounts rows for this workspace:', stale.rows);
  } catch (err) {
    console.error('Error:', err.message);
  } finally {
    await pool.end();
  }
})();