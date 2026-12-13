const { onDocumentWritten, onDocumentCreated } = require("firebase-functions/v2/firestore");
const { onSchedule } = require("firebase-functions/v2/scheduler");
const { getFirestore, FieldValue, Timestamp } = require("firebase-admin/firestore");
const { getMessaging } = require("firebase-admin/messaging");
const { createHash } = require("node:crypto");

async function send(uid, key, title) {
  if (!uid || uid.includes("/")) return;
  const db = getFirestore();
  if ((await db.collection("suspended").doc(uid).get()).exists) return;
  const user = db.collection("users").doc(uid);
  const id = createHash("sha256").update(key).digest("hex");
  try {
    await user.collection("notifications").doc(id).create({
      title,
      read: false,
      createdAt: FieldValue.serverTimestamp(),
    });
  } catch (error) {
    if (error.code === 6) return;
    throw error;
  }
  const devices = await user.collection("devices").limit(100).get();
  if (devices.empty) return;
  const result = await getMessaging().sendEachForMulticast({
    tokens: devices.docs.map((doc) => doc.data().token),
    notification: { title: "Medico", body: "Open Medico to see your update." },
  });
  await Promise.all(
    result.responses.map((r, i) =>
      r.error?.code === "messaging/registration-token-not-registered"
        ? devices.docs[i].ref.delete()
        : undefined,
    ),
  );
}
async function recipients(visit) {
  const doc = await getFirestore().collection("doctors").doc(visit.doctorId).get();
  return [visit.patientId, doc.data()?.userId];
}
exports.visitUpdate = onDocumentWritten("appointments/{id}", async (event) => {
  const visit = event.data.after.data();
  if (!visit || visit.status === event.data.before.data()?.status) return;
  const users = await recipients(visit);
  await Promise.all(users.map((uid) => send(uid, event.id, "Appointment " + visit.status)));
});
exports.chatUpdate = onDocumentCreated(
  "appointments/{id}/messages/{message}",
  async (event) => {
    const visit = (await event.data.ref.parent.parent.get()).data();
    if (!visit) return;
    const users = await recipients(visit);
    const target = users.find((uid) => uid !== event.data.data().senderId);
    await send(target, event.id, "New consultation message");
  },
);
exports.applicationUpdate = onDocumentWritten("doctorApplications/{uid}", async (event) => {
  const status = event.data.after.data()?.status;
  if (status) await send(event.params.uid, event.id, "Doctor application " + status);
});
exports.visitReminder = onSchedule("every 5 minutes", async () => {
  const now = Date.now();
  const visits = await getFirestore()
    .collection("appointments")
    .where("startAt", ">", Timestamp.fromMillis(now))
    .where("startAt", "<=", Timestamp.fromMillis(now + 15 * 60000))
    .get();
  for (const doc of visits.docs) {
    const visit = doc.data();
    if (visit.status !== "confirmed") continue;
    for (const uid of await recipients(visit)) {
      await send(uid, "reminder-" + doc.id, "Upcoming appointment within 15 minutes");
    }
  }
});
