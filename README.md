# Pinglo (Flutter)

A simple real-time 1-to-1 chat app built by **Stephen Jeremiah Haruna
(Ugasutun)** as a portfolio project. This is the Flutter version of Pinglo;
the earlier React Native version lives at
https://github.com/Ugasutun/pinglo-chat-app until this one replaces it.

Pick a username, see who is online, tap a person, and exchange messages in
real time — with typing indicators, timestamps, and delivered/read ticks.
The UI is original (warm paper, indigo and coral) and intentionally not a
copy of WhatsApp or any other messenger. One Flutter codebase runs on
Android, iOS, and web.

> Screenshots: add phone screenshots here after running on Android
> (join screen, people online, a conversation). Placeholder until then —
> no fake screenshots.

## Features (v1)

- Username-based join — no password, no account system yet
- Duplicate online username rejected by the server
- Live online users / contacts list
- 1-to-1 real-time messaging over Socket.io
- Session history when you open a chat
- Typing indicator
- Message timestamps, delivered (✓✓) and read (✓✓ read) ticks
- Responsive layout: single column on phones, people + chat side-by-side
  at 768px and wider (tablet/web)

## Stack

| Part | Tech |
|---|---|
| App | Flutter (Dart), `socket_io_client` |
| Server | Node.js, TypeScript, Express, Socket.io (`server/`) |
| Storage | In-memory for v1 (see Limitations), structured to swap in PostgreSQL |

## Run it locally

You need Flutter stable and Node.js 18+.

**1. Server** (terminal 1):

```bash
cd server
npm install
npm run dev        # http://localhost:4000  (GET /health to check)
```

On Windows PowerShell, if `npm` is blocked, use `npm.cmd install` and
`npm.cmd run dev`.

**2. App** (terminal 2, from the project root):

```bash
flutter pub get
flutter run
```

The default server URL is `http://10.0.2.2:4000`, which is your computer
as seen from the Android emulator.

**On a real phone** (for example a Pixel 8 on the same Wi-Fi as your
laptop), `localhost` and `10.0.2.2` will not reach the laptop. Find the
laptop's LAN IP (`ipconfig` on Windows, look for the Wi-Fi IPv4 address),
keep phone and laptop on the same router, and pass it in:

```bash
flutter run --dart-define=SERVER_URL=http://192.168.1.10:4000
```

Replace `192.168.1.10` with your laptop's actual LAN IP. Do not commit a
real LAN IP or any `.env` file.

Open Pinglo twice (second phone, emulator, or `flutter run -d chrome`
with `SERVER_URL=http://localhost:4000`) with two different usernames to
chat with yourself and verify delivery, typing, and read ticks.

**Checks:**

```bash
flutter analyze
flutter test
npm --prefix server test          # socket smoke test: join, message, typing, read
npm --prefix server run typecheck
```

## Limitations (honest)

- No real authentication: anyone can claim any free username. Do not use
  for private conversations.
- Messages and users are stored **in server memory only** — restarting
  the server clears everything, and offline users cannot receive messages.
- No encryption, no media/voice notes, no groups, no push notifications yet.
- Not published to the Play Store or App Store yet; runs in development
  with `flutter run`. Android cleartext HTTP is enabled for the local
  dev server only — use HTTPS/WSS before any real deployment.

## Roadmap

- [ ] Real auth (email/OTP) and user profiles
- [ ] PostgreSQL persistence + offline message queue
- [ ] Group chats
- [ ] Voice notes and image messages
- [ ] Push notifications
- [ ] End-to-end encryption research
- [ ] Play Store release build

## Author

Stephen Jeremiah Haruna — fullstack developer, Kaduna, Nigeria.
GitHub: [@Ugasutun](https://github.com/Ugasutun)
