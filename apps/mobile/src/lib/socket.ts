import { io, Socket } from "socket.io-client";

/** On a real phone, localhost is the phone itself.
 * Set EXPO_PUBLIC_SERVER_URL to your computer's LAN IP, e.g. http://192.168.1.10:4000 */
export const SERVER_URL = process.env.EXPO_PUBLIC_SERVER_URL ?? "http://localhost:4000";
export function createSocket(): Socket {
  return io(SERVER_URL, { transports: ["websocket", "polling"], autoConnect: true });
}
