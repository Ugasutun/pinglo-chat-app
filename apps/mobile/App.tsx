import React, { useEffect, useMemo, useRef, useState } from "react";
import { FlatList, KeyboardAvoidingView, Platform, Pressable, SafeAreaView, StyleSheet, Text, TextInput, View, useWindowDimensions } from "react-native";
import { StatusBar } from "expo-status-bar";
import type { Socket } from "socket.io-client";
import { createSocket } from "./src/lib/socket";
import { colors, radius } from "./src/lib/theme";
import type { Message, User } from "./src/lib/types";

const time = (iso: string) => new Date(iso).toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" });
const ticks = (m: Message) => m.status === "read" ? "✓✓ read" : m.status === "delivered" ? "✓✓" : "✓";

export default function App() {
  const { width } = useWindowDimensions();
  const wide = width >= 768;
  const socketRef = useRef<Socket | null>(null);
  const [username, setUsername] = useState("");
  const [me, setMe] = useState<User | null>(null);
  const [error, setError] = useState("");
  const [users, setUsers] = useState<User[]>([]);
  const [peer, setPeer] = useState<User | null>(null);
  const [messages, setMessages] = useState<Message[]>([]);
  const [draft, setDraft] = useState("");
  const [peerTyping, setPeerTyping] = useState(false);
  const peerRef = useRef<User | null>(null); peerRef.current = peer;

  const others = useMemo(() => users.filter(u => u.id !== me?.id), [users, me]);

  useEffect(() => () => { socketRef.current?.disconnect(); }, []);

  function join() {
    if (!username.trim()) { setError("Pick a username first"); return; }
    const socket = createSocket(); socketRef.current = socket;
    socket.on("connect", () => {
      socket.emit("join", username.trim(), (res: any) => {
        if (res?.ok) { setMe(res.user); setError(""); }
        else setError(res?.error ?? "Could not join. Is the server running?");
      });
    });
    socket.on("users", (list: User[]) => setUsers(list));
    socket.on("message:new", (m: Message) => {
      if (peerRef.current && m.from === peerRef.current.id) {
        setMessages(prev => [...prev, m]);
        socket.emit("message:read", m.from);
      }
    });
    socket.on("typing", (p: { from: string; isTyping: boolean }) => {
      if (peerRef.current?.id === p.from) setPeerTyping(p.isTyping);
    });
    socket.on("message:read", (p: { ids: string[] }) =>
      setMessages(prev => prev.map(m => p.ids.includes(m.id) ? { ...m, status: "read" } : m)));
    socket.on("connect_error", () => setError("Cannot reach server. Check EXPO_PUBLIC_SERVER_URL and that the server is running."));
  }

  function openChat(user: User) {
    setPeer(user); setPeerTyping(false);
    socketRef.current?.emit("history", user.id, (res: any) => setMessages(res?.messages ?? []));
    socketRef.current?.emit("message:read", user.id);
  }

  function send() {
    const text = draft.trim();
    if (!text || !peer) return;
    setDraft("");
    socketRef.current?.emit("typing", { to: peer.id, isTyping: false });
    socketRef.current?.emit("message:send", { to: peer.id, text }, (res: any) => {
      if (res?.ok) setMessages(prev => [...prev, res.message]);
      else setError(res?.error ?? "Message failed");
    });
  }

  if (!me) return (
    <SafeAreaView style={styles.screen}><StatusBar style="dark" />
      <View style={[styles.joinCard, wide && { maxWidth: 440, alignSelf: "center", width: "100%" }]}>
        <Text style={styles.logo}>Pinglo</Text>
        <Text style={styles.sub}>Simple real-time chat. Pick a username, see who is online, start talking.</Text>
        <TextInput style={styles.input} placeholder="Username, e.g. Sutun" value={username}
          onChangeText={setUsername} autoCapitalize="none" returnKeyType="go" onSubmitEditing={join} />
        {!!error && <Text style={styles.error}>{error}</Text>}
        <Pressable style={styles.primaryBtn} onPress={join}><Text style={styles.primaryBtnText}>Join chat</Text></Pressable>
        <Text style={styles.note}>Demo build: no password, messages live in server memory only.</Text>
      </View>
    </SafeAreaView>
  );

  const list = (
    <View style={[styles.panel, wide ? { width: 320 } : { flex: 1 }]}>
      <Text style={styles.h1}>People online</Text>
      <Text style={styles.sub}>Signed in as {me.username}</Text>
      <FlatList data={others} keyExtractor={u => u.id}
        ListEmptyComponent={<Text style={styles.empty}>No one else online yet. Open Pinglo on a second phone or emulator with a different username.</Text>}
        renderItem={({ item }) => (
          <Pressable style={styles.userRow} onPress={() => openChat(item)}>
            <View style={styles.avatar}><Text style={styles.avatarText}>{item.username[0]?.toUpperCase()}</Text></View>
            <View style={{ flex: 1 }}><Text style={styles.userName}>{item.username}</Text><Text style={styles.online}>● online</Text></View>
          </Pressable>)} />
    </View>
  );

  const chat = peer ? (
    <KeyboardAvoidingView style={{ flex: 1 }} behavior={Platform.OS === "ios" ? "padding" : undefined}>
      <View style={styles.chatHeader}>
        {!wide && <Pressable onPress={() => setPeer(null)}><Text style={styles.back}>‹ People</Text></Pressable>}
        <Text style={styles.h1}>{peer.username}</Text>
        <Text style={styles.sub}>{peerTyping ? "typing…" : "online"}</Text>
      </View>
      <FlatList data={messages} keyExtractor={m => m.id} contentContainerStyle={{ padding: 16, gap: 8 }}
        ListEmptyComponent={<Text style={styles.empty}>Say hello to {peer.username}.</Text>}
        renderItem={({ item }) => {
          const mine = item.from === me.id;
          return <View style={[styles.bubble, mine ? styles.mine : styles.theirs]}>
            <Text style={mine ? styles.bubbleTextMine : styles.bubbleText}>{item.text}</Text>
            <Text style={mine ? styles.metaMine : styles.meta}>{time(item.createdAt)}{mine ? `  ${ticks(item)}` : ""}</Text>
          </View>;
        }} />
      {!!error && <Text style={styles.error}>{error}</Text>}
      <View style={styles.composer}>
        <TextInput style={[styles.input, { flex: 1 }]} placeholder={`Message ${peer.username}`}
          value={draft} onChangeText={t => { setDraft(t); socketRef.current?.emit("typing", { to: peer.id, isTyping: t.length > 0 }); }}
          returnKeyType="send" onSubmitEditing={send} />
        <Pressable style={styles.primaryBtn} onPress={send}><Text style={styles.primaryBtnText}>Send</Text></Pressable>
      </View>
    </KeyboardAvoidingView>
  ) : <View style={[styles.panel, { flex: 1 }]}><Text style={styles.empty}>Pick a person to start chatting.</Text></View>;

  return <SafeAreaView style={styles.screen}><StatusBar style="dark" />
    <View style={{ flex: 1, flexDirection: wide ? "row" : "column" }}>
      {(wide || !peer) && list}{(wide || peer) && chat}
    </View></SafeAreaView>;
}

const styles = StyleSheet.create({
  screen: { flex: 1, backgroundColor: colors.paper },
  joinCard: { margin: 20, marginTop: 64, backgroundColor: colors.card, borderRadius: radius.lg, padding: 24, gap: 14, borderWidth: 1, borderColor: colors.border },
  logo: { fontSize: 40, fontWeight: "800", color: colors.primary },
  h1: { fontSize: 24, fontWeight: "800", color: colors.ink },
  sub: { color: colors.muted, fontSize: 15, lineHeight: 21 },
  note: { color: colors.muted, fontSize: 12 },
  error: { color: "#DC2626", paddingHorizontal: 16 },
  input: { backgroundColor: "#fff", borderWidth: 1, borderColor: "#E5E7EB", borderRadius: radius.md, paddingHorizontal: 14, paddingVertical: 12, fontSize: 16 },
  primaryBtn: { backgroundColor: colors.primary, borderRadius: radius.md, paddingHorizontal: 18, paddingVertical: 13, alignItems: "center" },
  primaryBtnText: { color: "#fff", fontWeight: "700", fontSize: 16 },
  panel: { padding: 20, gap: 8 },
  empty: { color: colors.muted, paddingVertical: 24, lineHeight: 21 },
  userRow: { flexDirection: "row", alignItems: "center", gap: 12, backgroundColor: colors.card, padding: 14, borderRadius: radius.md, marginTop: 10 },
  avatar: { width: 46, height: 46, borderRadius: 23, backgroundColor: colors.accent, alignItems: "center", justifyContent: "center" },
  avatarText: { color: "#fff", fontWeight: "800", fontSize: 19 },
  userName: { fontWeight: "700", fontSize: 17, color: colors.ink },
  online: { color: colors.online, fontSize: 13 },
  chatHeader: { padding: 16, paddingBottom: 8, gap: 2 },
  back: { color: colors.primary, fontWeight: "700", marginBottom: 6 },
  bubble: { maxWidth: "82%", padding: 12, borderRadius: radius.lg },
  mine: { alignSelf: "flex-end", backgroundColor: colors.bubbleMine, borderBottomRightRadius: 6 },
  theirs: { alignSelf: "flex-start", backgroundColor: colors.bubbleTheirs, borderBottomLeftRadius: 6, borderWidth: 1, borderColor: "#F3F4F6" },
  bubbleText: { color: colors.ink, fontSize: 16, lineHeight: 22 },
  bubbleTextMine: { color: "#fff", fontSize: 16, lineHeight: 22 },
  meta: { color: colors.muted, fontSize: 11, marginTop: 5, alignSelf: "flex-end" },
  metaMine: { color: "#C7D2FE", fontSize: 11, marginTop: 5, alignSelf: "flex-end" },
  composer: { flexDirection: "row", gap: 10, padding: 14, alignItems: "center" },
});
