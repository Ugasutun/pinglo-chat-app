# Pinglo architecture notes

v1 keeps the moving parts small: one Socket.io server holds presence and
messages in memory (`apps/server/src/store.ts`). The store exposes plain
methods (`join`, `leave`, `list`, `addMessage`, `history`, `markRead`) so a
Postgres implementation can replace it without touching socket handlers.

Presence is keyed by socket id; usernames must be unique among online users.
Read receipts are emitted to the sender when the recipient opens the chat or
receives a message while that chat is open.
