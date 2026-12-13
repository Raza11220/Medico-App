// Run only from a trusted workstation with Application Default Credentials.
const { initializeApp } = require("firebase-admin/app");
const { getAuth } = require("firebase-admin/auth");
const uid = process.argv[2];
if (!uid || process.argv[3] !== "--confirm") {
  throw new Error(
    "Usage: node functions/scripts/grant-admin.js <verified-account-uid> --confirm",
  );
}
initializeApp({ projectId: "medico-34a64" });
(async () => {
  const user = await getAuth().getUser(uid);
  if (!user.emailVerified || user.disabled)
    throw new Error("Require an active verified account");
  await getAuth().setCustomUserClaims(uid, { ...user.customClaims, admin: true });
  console.log("Admin claim added. Sign out and back in.");
})();
