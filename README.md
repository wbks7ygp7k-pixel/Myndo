# Myndo Alpha 0.1

Prvi profesionalno strukturiran razvojni paket Mynda.

## Kaj vsebuje

- `apps/web` – dosedanji delujoči spletni prototip 0.3.
- `apps/flutter` – Flutter Alpha z odjemalcem za LOOM API.
- `backend` – varen Node.js backend, ki kliče OpenAI Responses API.
- `.github/workflows` – osnovni avtomatski pregled kode.
- lokalni Git repozitorij z začetnim commitom.

## Najhitrejši preizkus AI povezave

1. Namesti Node.js 20 ali novejši.
2. Dvoklikni `ZAŽENI_BACKEND.bat`.
3. Ob prvem zagonu se odpre `backend/.env`.
4. Vnesi svoj OpenAI API ključ pri `OPENAI_API_KEY=` in shrani.
5. Ponovno zaženi `ZAŽENI_BACKEND.bat`.
6. V brskalniku odpri `http://127.0.0.1:8787/health`. Videti moraš `"ok":true` in `"aiConfigured":true`.

Test API-ja v PowerShellu:

```powershell
Invoke-RestMethod -Method Post `
  -Uri http://127.0.0.1:8787/api/loom/analyze `
  -ContentType 'application/json' `
  -Body '{"text":"V petek ob treh imam zobozdravnika, potem pa moram še v lekarno.","timezone":"Europe/Ljubljana"}'
```

## Flutter zagon

V mapi `apps/flutter` najprej ustvari platformne datoteke:

```bash
flutter create .
flutter pub get
flutter run --dart-define=MYNDO_API_URL=http://10.0.2.2:8787
```

- Android emulator uporablja `10.0.2.2` za dostop do računalnika.
- Pri fizičnem telefonu uporabi lokalni IP računalnika, npr. `http://192.168.1.50:8787`, backend pa bo treba pozneje poslušati na omrežnem vmesniku.
- Za iOS simulator je običajno `http://127.0.0.1:8787`.

## Varnost

OpenAI API ključ je samo v `backend/.env`. Nikoli ga ne vstavljaj v Flutter ali spletno aplikacijo in ga ne objavi na GitHubu.

## Izbira AI ponudnika

Gemini je privzeti ponudnik. V `backend/.env` nastavi:

```dotenv
AI_PROVIDER=gemini
GEMINI_API_KEY=...
GEMINI_MODEL=gemini-3.6-flash
```

OpenAI ostane na voljo z `AI_PROVIDER=openai`, `OPENAI_API_KEY=...` in
`OPENAI_MODEL=gpt-5-mini`. Po spremembi konfiguracije ponovno zaženi backend.
Aktivni ponudnik in model sta vidna na `/health`; API ključ se nikoli ne vrača
ali izpisuje.
