# Pinglo

A simple real-time 1-to-1 chat app built by **Stephen Jeremiah Haruna (Ugasutun)** as a portfolio project.

Pick a username, see who is online, tap a person, and exchange messages in real time — with typing indicators, timestamps, and delivered/read ticks. The UI is original (warm paper, indigo and coral) and intentionally not a copy of WhatsApp or any other messenger.

> Screenshots: add phone screenshots here after running on Android
> (join screen, people online, a conversation). Placeholder until then — no fake screenshots.

## Features (v1)

- Username-based join — no password, no account system yet
- Live online users / contacts list
- 1-to-1 real-time messaging over Socket.io
- Typing indicator
- Message timestamps, delivered (✓✓) and read (✓✓ read) ticks
- Conversation history for the current server session
- Responsive layout: single column on phones, people + chat side-by-side on tablet/wide screens

## Stack

| Part | Tech |
|---|---|
| Mobile | React Native, Expo, TypeScript |
| Server | Node.js, TypeScript, Express, Socket.io |
| Storage | In-memory for v1 (see Limitations), structured to swap in PostgreSQL |

## Architecture

```
apps/mobile   Expo app (App.tsx, src/lib: socket, theme, types)
apps/server   Express + Socket.io server
              src/index.ts  HTTP health/users + socket events
              src/store.ts  in-memory users/messages (swap for Postgres)
              src/types.ts  shared shapes
```

Socket events: `join`, `users`, `message:send`, `message:new`,
`history`, `typing`, `message:read`, `disconnect`.

## Run it locally

You need Node.js 18+ and the **Expo Go** app on your Android phone (e.g. Pixel).

**1. Server** (terminal 1):

```bash
cd apps/server
npm install
npm run dev        # http://localhost:4000  (GET /health to check)
```

**2. Mobile** (terminal 2):

```bash
cd apps/mobile
npm install
cp .env.example .env
```

On a real phone, `localhost` is the phone itself, so set `.env` to your
computer's LAN IP (same Wi-Fi), for example:

```
EXPO_PUBLIC_SERVER_URL=http://192.168.1.10:4000
```

Then:

```bash
npm start          # scan the QR code with Expo Go
```

Open Pinglo twice (second phone, emulator, or `npm run web`) with two
different usernames to chat with yourself and verify delivery, typing and read ticks.

**Checks:**

```bash
npm --prefix apps/server test          # socket smoke test: join, message, typing, read
npm --prefix apps/server run typecheck
```

## Limitations (honest)

- No real authentication: anyone can claim any free username. Do not use for private conversations.
- Messages and users are stored **in server memory only** — restarting the server clears everything, and offline users cannot receive messages.
- No encryption, no media/voice notes, no groups, no push notifications yet.
- Not published to the Play Store yet; runs through Expo Go in development.

## Roadmap

- [ ] Real auth (email/OTP) and user profiles
- [ ] PostgreSQL persistence + offline message queue
- [ ] Group chats
- [ ] Voice notes and image messages
- [ ] Push notifications
- [ ] End-to-end encryption research
- [ ] Play Store release build (EAS)

## Author

Stephen Jeremiah Haruna — fullstack developer, Kaduna, Nigeria.
GitHub: [@Ugasutun](https://github.com/Ugasutun)
