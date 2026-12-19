const { getFirestore, FieldValue } = require("firebase-admin/firestore");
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
  if (devices.empty) return 0;
  const result = await getMessaging().sendEachForMulticast({
    tokens: devices.docs.map((doc) => doc.data().token),
    notification: { title: "Medico", body: "Open Medico to see your update." },
  });
  if (result.failureCount) console.warn("Some devices failed:", result.responses.find((r) => r.error)?.error.code);
  await Promise.all(
    result.responses.map((r, i) =>
      r.error?.code === "messaging/registration-token-not-registered"
        ? devices.docs[i].ref.delete()
        : undefined,
    ),
  );
  return result.successCount;
}
async function recipients(visit) {
  const doc = await getFirestore().collection("doctors").doc(visit.doctorId).get();
  return [visit.patientId, doc.data()?.userId];
}
const statuses = new Set(["requested", "confirmed", "cancelled", "rejected", "completed"]);

function watchPatient(db, patientId, notify, fatal) {
  const states = new Map();
  const chats = new Map();
  let since;

  function deliver(visit, key, title, sender) {
    notify(visit, key, title, sender).catch((error) => {
      console.error("Delivery failed", error.code || "unknown");
    });
  }

  const stop = db.collection("appointments").where("patientId", "==", patientId)
    .onSnapshot((snapshot) => {
      const initial = !since;
      since ??= snapshot.readTime;
      for (const { type, doc } of snapshot.docChanges()) {
        const visit = doc.data();
        if (type === "removed" || visit.status !== "confirmed") {
          chats.get(doc.id)?.();
          chats.delete(doc.id);
        }
        if (type === "removed") {
          states.delete(doc.id);
          continue;
        }
        if (!initial && states.get(doc.id) !== visit.status && statuses.has(visit.status)) {
          deliver(visit, "visit/" + doc.id + "/" + visit.status, "Appointment " + visit.status);
        }
        states.set(doc.id, visit.status);
        if (visit.status !== "confirmed" || chats.has(doc.id)) continue;
        const messages = doc.ref.collection("messages").where("createdAt", ">", since);
        chats.set(doc.id, messages.onSnapshot((batch) => {
          for (const change of batch.docChanges()) {
            if (change.type !== "added") continue;
            const sender = change.doc.data().senderId;
            if (sender) deliver(visit, change.doc.ref.path, "New consultation message", sender);
          }
        }, fatal));
      }
      if (initial) {
        console.log("Ready. Listening for new appointment and chat updates.");
        console.log("Patient bookings:", states.size, "| Confirmed chats:", chats.size);
      }
    }, fatal);
  return () => {
    stop();
    for (const unsubscribe of chats.values()) unsubscribe();
  };
}

function targets(users, sender) {
  const unique = [...new Set(users.filter(Boolean))];
  if (sender && !unique.includes(sender)) return [];
  return unique.filter((uid) => uid !== sender);
}

async function dispatch(visit, key, title, sender) {
  const users = targets(await recipients(visit), sender);
  await Promise.all(users.map(async (uid) => {
    const count = await send(uid, key, title);
    if (count !== undefined) {
      const role = uid === visit.patientId ? "Patient" : "Doctor";
      console.log(role, title, "Inbox updated. FCM accepted:", count);
    }
  }));
}

async function startWorker(db, args, fatal, deliver = send) {
  const byVisit = args[0] === "--appointment";
  const id = byVisit ? args[1] : args[0];
  const recover = byVisit && args[2] === "--recover";
  if (!id || id.startsWith("--") || !/^[a-zA-Z0-9_-]{1,128}$/.test(id) ||
      args.length !== (byVisit ? (recover ? 3 : 2) : 1)) {
    throw new Error("Use PATIENT_UID or --appointment BOOKING_ID [--recover]");
  }
  const appointment = byVisit ? db.collection("appointments").doc(id) : null;
  const selected = byVisit ? (await appointment.get()).data() : null;
  const patientId = byVisit ? selected?.patientId : id;
  if (!patientId || patientId.includes("/")) throw new Error("Booking not found.");
  const user = db.collection("users").doc(patientId);
  if (!(await user.get()).exists) {
    throw new Error("No matching Medico account. Use --appointment with the booking ID.");
  }
  const devices = await user.collection("devices").limit(1).get();
  console.log("Medico worker v2 |", byVisit ? "Booking: " + selected.status : "Patient account verified",
    "| Patient push:", devices.empty ? "not registered" : "registered");
  if (devices.empty) {
    const hint = "No patient device registered. Sign in on Android and enable push.";
    if (recover) throw new Error(hint + " Then run the recovery command again.");
    console.warn(hint);
  }
  if (recover) {
    // Recheck the selected booking. Never replay all historical confirmations.
    const visit = (await appointment.get()).data();
    if (visit?.patientId !== patientId || visit.status !== "confirmed") {
      throw new Error("Cannot recover this booking (" + (visit?.status || "missing") +
        "). Use the confirmed booking ID, or omit --recover to watch new events.");
    }
    const count = await deliver(patientId, "visit/" + id + "/confirmed", "Appointment confirmed");
    console.log(count === undefined ? "Existing or suppressed notification. No resend."
      : "Patient confirmation saved. FCM accepted: " + count);
  }
  return watchPatient(db, patientId, dispatch, fatal);
}

module.exports = { send, recipients, watchPatient, targets, startWorker };

if (require.main === module) {
  const { initializeApp, deleteApp } = require("firebase-admin/app");
  const app = initializeApp({ projectId: "medico-34a64" });
  const fatal = (error) => {
    console.error("Worker stopped.", error.code || error.message);
    process.exit(1);
  };
  startWorker(getFirestore(), process.argv.slice(2), fatal).then((stop) => {
    process.once("SIGINT", async () => {
      stop();
      await deleteApp(app);
    });
  }).catch(fatal);
}
