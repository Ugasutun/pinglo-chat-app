export interface User { id: string; username: string; online: boolean; }
export interface Message {
  id: string; from: string; to: string; text: string;
  createdAt: string; status: "sent" | "delivered" | "read";
}
