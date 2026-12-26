# Pinglo architecture notes (Flutter)

Flutter client (`lib/`) talks Socket.io to the Node/TypeScript server in
`server/`, the same server/protocol as the earlier React Native Pinglo.
The server holds presence and messages in memory (`server/src/store.ts`);
its plain methods (`join`, `leave`, `list`, `addMessage`, `history`,
`markRead`) let a Postgres implementation replace it without touching
socket handlers.

Presence is keyed by socket id; usernames must be unique among online
users (duplicate online username is rejected). Read receipts are emitted
to the sender when the recipient opens the chat or receives a message
while that chat is open.

Socket events: `join`, `users`, `message:send`, `message:new`, `history`,
`typing`, `message:read`, `disconnect`.
