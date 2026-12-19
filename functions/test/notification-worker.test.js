const test = require("node:test");
const assert = require("node:assert/strict");
const { watchPatient, targets } = require("../src/notification-worker");

test("only the other participant receives chat updates", () => {
  assert.deepEqual(targets(["p", "d"], "p"), ["d"]);
  assert.deepEqual(targets(["p", "d"], "d"), ["p"]);
  assert.deepEqual(targets(["p", "d"], "stranger"), []);
  assert.deepEqual(targets(["p", undefined]), ["p"]);
});

test("skip history, watch confirmations, ignore read receipts and stop on closure", () => {
  const events = [];
  const listeners = {};
  const query = (name) => ({
    where(...filter) {
      assert.deepEqual(filter, name === "appointments"
        ? ["patientId", "==", "p"] : ["createdAt", ">", 10]);
      return this;
    },
    onSnapshot(callback) {
      listeners[name] = callback;
      return () => delete listeners[name];
    },
  });
  const stop = watchPatient({ collection: query }, "p", async (...args) => {
    events.push(args.slice(1));
  }, assert.fail);
  function visit(status) {
    const doc = { id: "v", ref: { collection: query }, data: () => ({ status }) };
    listeners.appointments({ readTime: 10, docChanges: () => [{ type: "added", doc }] });
  }
  visit("requested");
  assert.equal(events.length, 0);
  visit("confirmed");
  visit("confirmed");
  const msg = { data: () => ({ senderId: "d" }), ref: { path: "appointments/v/messages/m" } };
  for (const type of ["added", "modified"]) {
    listeners.messages({ docChanges: () => [{ type, doc: msg }] });
  }
  visit("completed");
  assert.deepEqual(events, [
    ["visit/v/confirmed", "Appointment confirmed", undefined],
    ["appointments/v/messages/m", "New consultation message", "d"],
    ["visit/v/completed", "Appointment completed", undefined],
  ]);
  assert.equal(listeners.messages, undefined);
  stop();
  assert.deepEqual(listeners, {});
});

const { startWorker } = require("../src/notification-worker");

function mockDatabase({ registered = true, exists = true, status = "confirmed" } = {}) {
  return {
    collection(name) {
      if (name === "appointments") return {
        doc: () => ({ get: async () => ({ data: () => ({ patientId: "patient", status }) }) }),
        where(field, operator, uid) {
          assert.deepEqual([field, operator, uid], ["patientId", "==", "patient"]);
          return { onSnapshot: () => () => {} };
        },
      };
      assert.equal(name, "users");
      return { doc: () => ({
        get: async () => ({ exists }),
        collection: () => ({ limit: () => ({ get: async () => ({ empty: !registered }) }) }),
      }) };
    },
  };
}

test("refuse a nonexistent user instead of reporting Ready", async () => {
  await assert.rejects(startWorker(mockDatabase({ exists: false }), ["wrong"], assert.fail),
    /No matching Medico account/);
});

test("use booking owner and the live event deduplication key for one recovery", async () => {
  const events = [];
  const stop = await startWorker(mockDatabase(), ["--appointment", "booking", "--recover"],
    assert.fail, async (...args) => { events.push(args); return 1; });
  stop();
  assert.deepEqual(events, [["patient", "visit/booking/confirmed", "Appointment confirmed"]]);
});

test("do not consume recovery for missing devices or unconfirmed visits", async () => {
  const args = ["--appointment", "booking", "--recover"];
  await assert.rejects(startWorker(mockDatabase({ registered: false }), args, assert.fail, assert.fail),
    /No patient device/);
  await assert.rejects(startWorker(mockDatabase({ status: "requested" }), args, assert.fail, assert.fail),
    /Cannot recover this booking/);
});

test("reject a flag masquerading as a patient ID", async () => {
  await assert.rejects(startWorker(mockDatabase(), ["--recover"], assert.fail), /PATIENT_UID/);
});

test("a cancelled booking can still select the patient without replaying history", async () => {
  const stop = await startWorker(mockDatabase({ status: "cancelled" }),
    ["--appointment", "oldBooking"], assert.fail, assert.fail);
  stop();
});
