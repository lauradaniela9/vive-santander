import pg from "pg";

const connectionString = process.env.DATABASE_URL;
const usaSsl =
  /sslmode=require|\.supabase\.(com|co)|\.neon\.tech/.test(connectionString ?? "");

const pool = new pg.Pool({
  connectionString,
  max: 10,
  connectionTimeoutMillis: 8000,
  ...(usaSsl ? { ssl: { rejectUnauthorized: false } } : {}),
});

export const query = (text, params) => pool.query(text, params);

export async function withTransaction(fn) {
  const client = await pool.connect();
  try {
    await client.query("BEGIN");
    const result = await fn(client);
    await client.query("COMMIT");
    return result;
  } catch (error) {
    await client.query("ROLLBACK");
    throw error;
  } finally {
    client.release();
  }
}

export async function closePool() {
  await pool.end();
}
