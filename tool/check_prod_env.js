const fs = require('node:fs');
const path = require('node:path');

const root = path.join(__dirname, '..');
const target = process.argv[2] ?? path.join(root, 'env', 'prod.json');
const example = path.join(root, 'env', 'example.json');

function readJson(file) {
  try {
    return JSON.parse(fs.readFileSync(file, 'utf8'));
  } catch {
    fail(`cannot read ${path.basename(file)} as JSON`);
  }
}

function fail(reason) {
  console.error(`Deploy stopped: ${reason}. See README, "Web hosting (Firebase)".`);
  process.exit(1);
}

const config = readJson(target);
const placeholders = readJson(example);
const url = String(config.SUPABASE_URL ?? '').trim();
const key = String(config.SUPABASE_ANON_KEY ?? '').trim();

if (!url.startsWith('https://')) fail('SUPABASE_URL must start with https://');
if (!key || key === placeholders.SUPABASE_ANON_KEY) {
  fail('SUPABASE_ANON_KEY is empty or still the placeholder');
}

console.log(`${path.basename(target)} is ready for production`);
