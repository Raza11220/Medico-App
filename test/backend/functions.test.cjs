const { test } = require("node:test");
const assert = require("node:assert/strict");
const functions = require("../../functions/index.js");
const verified = { uid: "example", token: { email_verified: true } };
const denied = (request, code) =>
  assert.rejects(() => functions.prepareVisit.run(request), { code });
test("video token requires authentication", async () => {
  await assert.rejects(
    () =>
      functions.getAgoraToken.run({
        rawRequest: { headers: {} },
        data: { appointmentId: "sample" },
      }),
    { code: "unauthenticated" },
  );
});
test("visit assistant requires a verified account", async () => {
  await denied({ data: {} }, "permission-denied");
  await denied({ auth: { token: {} }, data: {} }, "permission-denied");
});
test("visit assistant rejects missing consent", async () => {
  await denied({ auth: verified, data: { notes: "sample" } }, "invalid-argument");
});
test("visit assistant rejects empty notes and non-JPEG input", async () => {
  for (const data of [{ notes: " " }, { notes: "example", image: "abc" }]) {
    await denied({ auth: verified, data: { consent: true, ...data } }, "invalid-argument");
  }
});
