import type { Message, User } from "./types";

/**
 * In-memory store for v1 (demo/portfolio).
 * Swap this class for a Postgres-backed repository later without
 * changing the socket handlers: keep the same method signatures.
 */
export class Store {
  private users = new Map<string, User>();       // socketId -> user
  private byName = new Map<string, string>();    // username -> socketId
  private messages: Message[] = [];

  join(socketId: string, rawUsername: string): User {
    const username = rawUsername.trim().slice(0, 24);
    if (!username) throw new Error("Username is required");
    const existing = this.byName.get(username.toLowerCase());
    if (existing && existing !== socketId) throw new Error("That username is already online");
    const user: User = { id: socketId, username, online: true };
    this.users.set(socketId, user);
    this.byName.set(username.toLowerCase(), socketId);
    return user;
  }
  leave(socketId: string): User | undefined {
    const user = this.users.get(socketId);
    if (user) { this.users.delete(socketId); this.byName.delete(user.username.toLowerCase()); }
    return user;
  }
  get(socketId: string) { return this.users.get(socketId); }
  list(): User[] { return [...this.users.values()].sort((a,b)=>a.username.localeCompare(b.username)); }
  addMessage(m: Message) { this.messages.push(m); return m; }
  history(a: string, b: string): Message[] {
    return this.messages.filter(m => (m.from===a && m.to===b) || (m.from===b && m.to===a));
  }
  markRead(reader: string, peer: string): string[] {
    const ids: string[] = [];
    for (const m of this.messages) {
      if (m.to === reader && m.from === peer && m.status !== "read") { m.status = "read"; ids.push(m.id); }
    }
    return ids;
  }
}
