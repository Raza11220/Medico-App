// Use only against a local demo Firestore emulator. Never contact a real project.
import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
const project = "demo-medico";
const host = process.env.FIRESTORE_EMULATOR_HOST;
assert.match(host ?? "", /^(127\.0\.0\.1|localhost):[0-9]+$/);
const root = "projects/" + project + "/databases/(default)/documents";
const endpoint = "http://" + host + "/v1/" + root;
const run = randomUUID();
const patient = "patient-" + run;
const doctor = "doctor-" + run;
const visitor = "other-" + run;
const enc = (data) => Buffer.from(JSON.stringify(data)).toString("base64url");
function token(uid) {
  const now = Math.floor(Date.now() / 1000);
  return (
    enc({ alg: "none", typ: "JWT" }) +
    "." +
    enc({
      sub: uid,
      user_id: uid,
      iat: now,
      exp: now + 3600,
      auth_time: now,
      aud: project,
      iss: "https://securetoken.google.com/" + project,
      firebase: { sign_in_provider: "password" },
      email: uid + "@example.test",
    }) +
    "."
  );
}
async function request(uid, path, expected, body) {
  const response = await fetch(endpoint + path, {
    headers: {
      Authorization: "Bearer " + (uid === "seed" ? "owner" : token(uid)),
      "Content-Type": "application/json",
    },
    method: body ? "POST" : "GET",
    body: body ? JSON.stringify(body) : undefined,
  });
  assert.equal(response.status, expected, await response.text());
}
function put(path, data, timestamps = []) {
  const fields = {};
  for (const [k, v] of Object.entries(data)) {
    fields[k] =
      typeof v === "string"
        ? { stringValue: v }
        : typeof v === "boolean"
          ? { booleanValue: v }
          : typeof v === "number"
            ? { integerValue: String(v) }
            : { timestampValue: v.toISOString() };
  }
  return {
    update: { name: root + "/" + path, fields },
    updateTransforms: timestamps.map((fieldPath) => ({
      fieldPath,
      setToServerValue: "REQUEST_TIME",
    })),
  };
}
const commit = (uid, writes, status = 200) => request(uid, ":commit", status, { writes });
const startAt = new Date((Math.ceil(Date.now() / 1800000) + 2) * 1800000);
const endAt = new Date(+startAt + 1800000);
const slotId = "slot_" + startAt.getTime();
const listing = "doctors/" + doctor;
const slot = listing + "/slots/" + slotId;
const visit = "appointments/" + run;
const info = {
  doctorId: doctor,
  patientId: patient,
  patientName: "Example",
  slotId,
  startAt,
  endAt,
  fee: 500,
  currency: "PKR",
};
await commit("seed", [
  put(listing, {
    userId: doctor,
    isPublished: true,
    consultationFee: 500,
    currency: "PKR",
  }),
]);
await commit(patient, [
  put("users/" + patient, { name: "Example" }, ["createdAt", "updatedAt"]),
]);
await request(visitor, "/users/" + patient, 403);
await request(patient, "/" + listing, 200);
await commit(
  patient,
  [put("doctors/" + patient, { userId: patient, isPublished: true })],
  403,
);
await commit(doctor, [put(slot, { status: "available", startAt, endAt })]);
const booking = put(visit, { ...info, status: "requested" }, ["createdAt"]);
await commit(patient, [booking], 403);
await commit(patient, [
  booking,
  put(slot, { status: "reserved", appointmentId: run, startAt, endAt }),
]);
await request(visitor, "/" + visit, 403);
await request(doctor, "/" + visit, 200);
const patch = (status) => ({
  update: { name: root + "/" + visit, fields: { status: { stringValue: status } } },
  updateMask: { fieldPaths: ["status"] },
  updateTransforms: [{ fieldPath: "updatedAt", setToServerValue: "REQUEST_TIME" }],
});
await commit(patient, [patch("confirmed")], 403);
await commit(doctor, [patch("confirmed")]);
const chat = visit + "/messages/message";
await commit(patient, [put(chat, { senderId: doctor, text: "spoof" }, ["createdAt"])], 403);
await commit(patient, [put(chat, { senderId: patient, text: "Hello" }, ["createdAt"])]);
await request(visitor, "/" + chat, 403);
await commit(patient, [patch("cancelled")], 403);
await commit(patient, [
  patch("cancelled"),
  put(slot, { status: "available", startAt, endAt }),
]);
await commit(
  patient,
  [put(visit + "/messages/late", { senderId: patient, text: "closed" }, ["createdAt"])],
  403,
);
console.log(
  "Passed profile isolation, doctor verification, reservation, confirmation, chat and cancellation checks.",
);
