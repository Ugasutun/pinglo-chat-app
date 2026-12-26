import { io as client } from "socket.io-client";
import { createApp } from "./index";

async function main() {
  const { httpServer } = createApp();
  await new Promise<void>(r => httpServer.listen(0, r));
  const addr = httpServer.address();
  if (!addr || typeof addr === "string") throw new Error("No address");
  const url = `http://127.0.0.1:${addr.port}`;
  const a = client(url), b = client(url);
  const wait = (s: typeof a, ev: string) => new Promise<any>(res => s.once(ev, res));
  await Promise.all([wait(a,"connect"), wait(b,"connect")]);
  const joinA: any = await new Promise(res => a.emit("join","Ada",res));
  const joinB: any = await new Promise(res => b.emit("join","Bola",res));
  if (!joinA.ok || !joinB.ok) throw new Error("Join failed");
  const received = wait(b, "message:new");
  const sent: any = await new Promise(res => a.emit("message:send",{to:joinB.user.id,text:"Hello Bola"},res));
  const msg = await received;
  if (!sent.ok || msg.text !== "Hello Bola" || msg.status !== "delivered") throw new Error("Message exchange failed");
  const typing = wait(b, "typing");
  a.emit("typing",{to:joinB.user.id,isTyping:true});
  if (!(await typing).isTyping) throw new Error("Typing failed");
  const read = wait(a, "message:read");
  b.emit("message:read", joinA.user.id);
  if (!(await read).ids.includes(msg.id)) throw new Error("Read receipt failed");
  console.log("SMOKE OK: join, 1-to-1 message, typing, read receipt");
  a.close(); b.close(); httpServer.close();
}
main().catch(e => { console.error(e); process.exit(1); });
