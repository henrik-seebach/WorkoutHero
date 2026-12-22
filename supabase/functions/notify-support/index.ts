// Schickt neue Support-Nachrichten (Feedback, Problem, Übungswunsch, Meldung)
// per E-Mail an das Support-Postfach. Aufgerufen vom Datenbank-Trigger auf
// user_messages. Sicherheit: Es wird nur die ID übergeben. Die Funktion liest
// die Nachricht selbst aus der DB und verschickt jede Nachricht höchstens
// einmal (emailed_at).
import nodemailer from "npm:nodemailer@6.9.16";
import { createClient } from "npm:@supabase/supabase-js@2";

const SUPPORT = "workoutherosupport@gmail.com";

const SUBJECTS: Record<string, string> = {
  exercise_request: "Übungswunsch",
  feedback: "Feedback",
  bug: "Problem gemeldet",
  report: "⚠️ NUTZER GEMELDET",
};

function esc(s: string) {
  return s.replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]!));
}

// Neuer Secret Key (sb_secret_...), Fallback auf den alten service_role Key.
function adminKey(): string {
  try {
    const keys = JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") ?? "{}");
    if (keys["default"]) return keys["default"];
  } catch (_) { /* ignorieren */ }
  return Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
}

Deno.serve(async (req) => {
  try {
    const { id } = await req.json();
    if (typeof id !== "string") return new Response("bad request", { status: 400 });

    const db = createClient(Deno.env.get("SUPABASE_URL")!, adminKey());

    const { data: msg } = await db
      .from("user_messages")
      .select("*")
      .eq("id", id)
      .is("emailed_at", null)
      .maybeSingle();
    if (!msg) return new Response("nothing to send", { status: 200 });

    let username: string | null = null;
    if (msg.user_id) {
      const { data: p } = await db.from("profiles").select("username").eq("id", msg.user_id).maybeSingle();
      username = p?.username ?? null;
    }

    let reported = "";
    if (msg.reported_user) {
      const { data: r } = await db.from("profiles").select("username, avatar_path")
        .eq("id", msg.reported_user).maybeSingle();
      reported =
        `Gemeldeter Nutzer: ${r?.username ? "@" + r.username : "–"}\n` +
        `Nutzer-ID: ${msg.reported_user}\n` +
        `Profilbild-Pfad: ${r?.avatar_path ?? "kein Bild"}\n`;
    }

    const pass = Deno.env.get("GMAIL_APP_PASSWORD");
    if (!pass) return new Response("GMAIL_APP_PASSWORD missing", { status: 500 });

    const kind = SUBJECTS[msg.type] ?? msg.type;
    const preview = String(msg.message).replace(/\s+/g, " ").slice(0, 60);
    const transporter = nodemailer.createTransport({
      host: "smtp.gmail.com",
      port: 465,
      secure: true,
      auth: { user: SUPPORT, pass },
    });

    await transporter.sendMail({
      from: `Workout Hero App <${SUPPORT}>`,
      to: SUPPORT,
      replyTo: msg.email ?? undefined,
      subject: `[Workout Hero] ${kind}: ${preview}`,
      text:
        `${kind}\n\n${msg.message}\n\n${reported ? reported + "\n" : ""}---\n` +
        `Von: ${username ? "@" + username : "–"} (${msg.email ?? "keine E-Mail"})\n` +
        `App-Version: ${msg.app_version ?? "–"}\n` +
        `Zeit: ${msg.created_at}\nID: ${msg.id}`,
      html:
        `<h3>${esc(kind)}</h3><p style="white-space:pre-wrap">${esc(String(msg.message))}</p>` +
        (reported ? `<p style="white-space:pre-wrap;background:#fff3cd;padding:8px">${esc(reported)}</p>` : "") +
        `<hr><p style="color:#666;font-size:12px">Von: ${esc(username ? "@" + username : "–")} (${esc(msg.email ?? "keine E-Mail")})<br>` +
        `App-Version: ${esc(msg.app_version ?? "–")}<br>Zeit: ${esc(String(msg.created_at))}<br>ID: ${esc(msg.id)}</p>` +
        `<p style="color:#666;font-size:12px">Tipp: Einfach auf diese Mail antworten, dann geht die Antwort an den Nutzer.</p>`,
    });

    await db.from("user_messages").update({ emailed_at: new Date().toISOString() }).eq("id", id);
    return new Response("sent", { status: 200 });
  } catch (e) {
    console.error("notify-support failed", e);
    return new Response("error", { status: 500 });
  }
});
