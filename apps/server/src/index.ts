import cors from "cors";
import express from "express";
import { createServer } from "http";
import { randomUUID } from "crypto";
import { Server } from "socket.io";
import { Store } from "./store";
import type { Message } from "./types";

export function createApp() {
  const app = express();
  app.use(cors());
  app.use(express.json());
  const httpServer = createServer(app);
  const io = new Server(httpServer, { cors: { origin: "*" } });
  const store = new Store();

  app.get("/health", (_req, res) => res.json({ ok: true, app: "pinglo", usersOnline: store.list().length }));
  app.get("/users", (_req, res) => res.json({ users: store.list() }));

  io.on("connection", (socket) => {
    socket.on("join", (username: string, ack?: (r: unknown) => void) => {
      try {
        const user = store.join(socket.id, String(username ?? ""));
        socket.emit("users", store.list());
        socket.broadcast.emit("users", store.list());
        ack?.({ ok: true, user });
      } catch (e) {
        ack?.({ ok: false, error: e instanceof Error ? e.message : "Could not join" });
      }
    });

    socket.on("message:send", (payload: { to: string; text: string }, ack?: (r: unknown) => void) => {
      const sender = store.get(socket.id);
      const text = String(payload?.text ?? "").trim().slice(0, 2000);
      const to = String(payload?.to ?? "");
      if (!sender || !text || !store.get(to)) { ack?.({ ok: false, error: "Recipient is not online" }); return; }
      const message: Message = {
        id: randomUUID(), from: socket.id, to, text,
        createdAt: new Date().toISOString(), status: "delivered",
      };
      store.addMessage(message);
      io.to(to).emit("message:new", message);
      ack?.({ ok: true, message });
    });

    socket.on("history", (peerId: string, ack?: (r: unknown) => void) => {
      ack?.({ ok: true, messages: store.history(socket.id, String(peerId)) });
    });

    socket.on("typing", (payload: { to: string; isTyping: boolean }) => {
      if (payload?.to) io.to(payload.to).emit("typing", { from: socket.id, isTyping: !!payload.isTyping });
    });

    socket.on("message:read", (peerId: string) => {
      const ids = store.markRead(socket.id, String(peerId));
      if (ids.length) io.to(String(peerId)).emit("message:read", { by: socket.id, ids });
    });

    socket.on("disconnect", () => {
      if (store.leave(socket.id)) io.emit("users", store.list());
    });
  });

  return { app, httpServer, io, store };
}

if (require.main === module) {
  const port = Number(process.env.PORT ?? 4000);
  const { httpServer } = createApp();
  httpServer.listen(port, () => console.log(`Pinglo server listening on http://localhost:${port}`));
}
