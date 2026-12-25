// firestore.rules denemesi: yerel benzeticide, gerçek hesaplara dokunmadan.
// Çalıştırma: firebase.cmd emulators:exec --only firestore --project demo-okibi "node tool/rules_test.mjs"

const base =
  `http://${process.env.FIRESTORE_EMULATOR_HOST}` +
  '/v1/projects/demo-okibi/databases/(default)/documents';

// Benzetici imzasız jeton kabul eder; gerçek sunucu etmez.
const part = (value) => Buffer.from(JSON.stringify(value)).toString('base64url');
const token = (uid, verified = true) =>
  `${part({ alg: 'none' })}.${part({
    sub: uid,
    user_id: uid,
    email_verified: verified,
    iss: 'https://securetoken.google.com/demo-okibi',
    aud: 'demo-okibi',
    iat: Math.floor(Date.now() / 1000),
    exp: Math.floor(Date.now() / 1000) + 3600,
  })}.`;

async function call(method, path, auth, fields) {
  const response = await fetch(`${base}/${path}`, {
    method,
    headers: auth ? { Authorization: `Bearer ${auth}` } : {},
    body: fields && JSON.stringify({ fields }),
  });
  return response.status;
}

const account = (changes = {}) => ({
  username: { stringValue: 'Ayşe' },
  consentVersion: { integerValue: '1' },
  consentAt: { timestampValue: '2026-12-23T00:00:00Z' },
  sensitivities: { arrayValue: { values: [{ stringValue: 'gluten' }] } },
  ...changes,
});
const wallet = (coins, owned = [], scans = 1) =>
  account({
    coins: { integerValue: `${coins}` },
    owned: { arrayValue: { values: owned.map((id) => ({ stringValue: id })) } },
    earnedDay: { stringValue: '2026-12-25' },
    earnedScans: {
      arrayValue: { values: Array.from({ length: scans }, () => ({ stringValue: 'label' })) },
    },
  });
// Adım adım 10'ar coin biriktirir.
const save = (from, to, owned) =>
  Array.from({ length: (to - from) / 10 }, (_, i) => [
    `coin ${from + 10 * (i + 1)} olur`, true,
    ['PATCH', 'users/ayse', ayse, wallet(from + 10 * (i + 1), owned)],
  ]);
const scan = { status: { stringValue: 'safe' } };

const ayse = token('ayse');
const mehmet = token('mehmet');
const unverified = token('ayse', false);

// [açıklama, izin verilmeli mi, istek]; sıra önemli.
const steps = [
  ['hesap yokken tarama yazılamaz', false, ['PATCH', 'users/ayse/scans/1', ayse, scan]],
  ['doğrulanmamış hesap yazamaz', false, ['PATCH', 'users/ayse', unverified, account()]],
  ['girişsiz yazılamaz', false, ['PATCH', 'users/ayse', null, account()]],
  ['başkasının hesabı açılamaz', false, ['PATCH', 'users/ayse', mehmet, account()]],
  ['kısa kullanıcı adı reddedilir', false, ['PATCH', 'users/ayse', ayse, account({ username: { stringValue: 'ab' } })]],
  ['fazladan alan reddedilir', false, ['PATCH', 'users/ayse', ayse, account({ phone: { stringValue: '1' } })]],
  ['coinli hesap açılamaz', false, ['PATCH', 'users/ayse', ayse, wallet(10)]],
  ['kendi hesabını açar', true, ['PATCH', 'users/ayse', ayse, account()]],
  ['kendi hesabını okur', true, ['GET', 'users/ayse', ayse]],
  ['başkası hesabı okuyamaz', false, ['GET', 'users/ayse', mehmet]],
  ['girişsiz okunamaz', false, ['GET', 'users/ayse', null]],
  ['kendi taramasını yazar', true, ['PATCH', 'users/ayse/scans/1', ayse, scan]],
  ['kendi taramalarını listeler', true, ['GET', 'users/ayse/scans', ayse]],
  ['başkası taramaları okuyamaz', false, ['GET', 'users/ayse/scans', mehmet]],
  ['başkası tarama silemez', false, ['DELETE', 'users/ayse/scans/1', mehmet]],
  ['silinenlere yazar', true, ['PATCH', 'users/ayse/deleted_scans/1', ayse, scan]],
  ['başkası silinenleri okuyamaz', false, ['GET', 'users/ayse/deleted_scans', mehmet]],
  ['kullanıcılar listelenemez', false, ['GET', 'users', ayse]],
  ['başka bölüm kapalıdır', false, ['PATCH', 'other/1', ayse, scan]],
  ['birden 1000 coin yazılamaz', false, ['PATCH', 'users/ayse', ayse, wallet(1000)]],
  ...save(0, 200),
  ['başkası coin yazamaz', false, ['PATCH', 'users/ayse', mehmet, wallet(210)]],
  ['günde 11 tarama kazandırmaz', false, ['PATCH', 'users/ayse', ayse, wallet(210, [], 11)]],
  ['bedava tema alınamaz', false, ['PATCH', 'users/ayse', ayse, wallet(200, ['theme:okyanus'])]],
  ['ucuza tema alınamaz', false, ['PATCH', 'users/ayse', ayse, wallet(100, ['theme:okyanus'])]],
  ['bilinmeyen ürün alınamaz', false, ['PATCH', 'users/ayse', ayse, wallet(0, ['araba:kirmizi'])]],
  ['iki tema birden alınamaz', false, ['PATCH', 'users/ayse', ayse, wallet(0, ['theme:okyanus', 'theme:gul'])]],
  ['fiyatıyla tema alır', true, ['PATCH', 'users/ayse', ayse, wallet(0, ['theme:okyanus'])]],
  ['coin yetmeden alınamaz', false, ['PATCH', 'users/ayse', ayse, wallet(-200, ['theme:okyanus', 'theme:gul'])]],
  ['alınan tema geri verilemez', false, ['PATCH', 'users/ayse', ayse, wallet(200)]],
  ['cüzdan varken hassasiyet değişir', true, ['PATCH', 'users/ayse', ayse, { ...wallet(0, ['theme:okyanus']), sensitivities: { arrayValue: { values: [] } } }]],
  ...save(0, 100, ['theme:okyanus']),
  ['fiyatıyla yazı tipi alır', true, ['PATCH', 'users/ayse', ayse, wallet(0, ['theme:okyanus', 'font:nunito'])]],
  ...save(0, 300, ['theme:okyanus', 'font:nunito']),
  ['ses 200 coine alınamaz', false, ['PATCH', 'users/ayse', ayse, wallet(100, ['theme:okyanus', 'font:nunito', 'voice:en_emma'])]],
  ['fiyatıyla ses alır', true, ['PATCH', 'users/ayse', ayse, wallet(0, ['theme:okyanus', 'font:nunito', 'voice:en_emma'])]],
  ['kendi taramasını siler', true, ['DELETE', 'users/ayse/scans/1', ayse]],
  ['kendi hesabını siler', true, ['DELETE', 'users/ayse', ayse]],
];

let failures = 0;
for (const [name, allowed, request] of steps) {
  const status = await call(...request);
  const ok = status === (allowed ? 200 : 403);
  if (!ok) failures++;
  console.log(`${ok ? 'OK  ' : 'HATA'} ${name} (${status})`);
}
console.log(failures ? `${failures} hata` : 'Bütün kurallar doğru');
process.exit(failures ? 1 : 0);
