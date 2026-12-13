const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { defineSecret } = require("firebase-functions/params");
const { getAuth } = require("firebase-admin/auth");
const { getFirestore, Timestamp } = require("firebase-admin/firestore");
const { RtcTokenBuilder, RtcRole } = require("agora-token");
const { createHash } = require("node:crypto");

const db = getFirestore();

const AGORA_APP_ID = "df794273dd664fdca5f9e9b3a4ba8df5";
const agoraCertificate = defineSecret("AGORA_APP_CERTIFICATE");

exports.getAgoraToken = onCall(
  {
    region: "us-central1",
    maxInstances: 2,
    timeoutSeconds: 30,
    secrets: [agoraCertificate],
  },
  async (request) => {
    // Explicit verification also protects local emulator requests.
    const authorization = request.rawRequest.headers.authorization || "";

    const match = authorization.match(/^Bearer (.+)$/i);

    if (!match) {
      throw new HttpsError("unauthenticated", "Please sign in before joining a call.");
    }

    let user;

    try {
      user = await getAuth().verifyIdToken(match[1], true);
    } catch (error) {
      // Do not log the token or credentials.
      if (
        typeof error.code === "string" &&
        (error.code.startsWith("auth/id-token") ||
          error.code === "auth/argument-error" ||
          error.code === "auth/user-disabled" ||
          error.code === "auth/user-not-found")
      ) {
        throw new HttpsError(
          "unauthenticated",
          "Your session has expired. Please sign in again.",
        );
      }

      throw new HttpsError(
        "unavailable",
        "Login verification is unavailable. Check backend credentials.",
      );
    }

    const appointmentId = request.data?.appointmentId;

    if (
      typeof appointmentId !== "string" ||
      !/^[A-Za-z0-9_-]{1,128}$/.test(appointmentId)
    ) {
      throw new HttpsError("invalid-argument", "A valid appointment ID is required.");
    }

    try {
      const appointmentSnapshot = await db
        .collection("appointments")
        .doc(appointmentId)
        .get();

      const booking = appointmentSnapshot.data();

      if (
        !booking ||
        typeof booking.doctorId !== "string" ||
        booking.doctorId.length === 0 ||
        booking.doctorId.includes("/")
      ) {
        throw new HttpsError("permission-denied", "This consultation is unavailable.");
      }

      const doctorSnapshot = await db.collection("doctors").doc(booking.doctorId).get();

      const doctor = doctorSnapshot.data();

      for (const participant of [user.uid, doctor?.userId]) {
        if (
          participant &&
          (await db.collection("suspended").doc(participant).get()).exists
        ) {
          throw new HttpsError("permission-denied", "Account unavailable.");
        }
      }
      const isPatient = booking.patientId === user.uid;
      const isDoctor = doctor?.userId === user.uid;

      if (!isPatient && !isDoctor) {
        throw new HttpsError("permission-denied", "You cannot join this consultation.");
      }

      if (!doctor || doctor.isPublished !== true) {
        throw new HttpsError(
          "failed-precondition",
          "This doctor is currently unavailable.",
        );
      }

      if (booking.status !== "confirmed") {
        throw new HttpsError(
          "failed-precondition",
          "The appointment must be confirmed before joining.",
        );
      }

      if (
        !(booking.startAt instanceof Timestamp) ||
        !(booking.endAt instanceof Timestamp) ||
        booking.endAt.toMillis() <= booking.startAt.toMillis()
      ) {
        throw new HttpsError("failed-precondition", "The appointment time is invalid.");
      }

      const now = Date.now();

      // Join from 10 minutes before the appointment
      // until 15 minutes after its scheduled end.
      const opensAt = booking.startAt.toMillis() - 10 * 60 * 1000;
      const closesAt = booking.endAt.toMillis() + 15 * 60 * 1000;

      if (now < opensAt) {
        throw new HttpsError(
          "failed-precondition",
          "The call opens 10 minutes before your appointment.",
        );
      }

      if (now >= closesAt) {
        throw new HttpsError(
          "failed-precondition",
          "This consultation's calling window has ended.",
        );
      }

      const certificate = agoraCertificate.value().trim();

      if (!/^[a-fA-F0-9]{32}$/.test(certificate)) {
        throw new HttpsError(
          "failed-precondition",
          "The Agora certificate is not configured correctly.",
        );
      }

      // The backend assigns the channel and UID.
      // The client cannot choose another appointment's channel.
      const channelName =
        "medico_" +
        createHash("sha256")
          .update(`medico-34a64:${appointmentId}`)
          .digest("hex")
          .slice(0, 40);

      const uid = isDoctor ? 2 : 1;

      const expiresIn = Math.min(900, Math.floor((closesAt - now) / 1000));

      if (expiresIn < 30) {
        throw new HttpsError(
          "failed-precondition",
          "This consultation is ending. Joining is unavailable.",
        );
      }

      const token = RtcTokenBuilder.buildTokenWithUid(
        AGORA_APP_ID,
        certificate,
        channelName,
        uid,
        RtcRole.PUBLISHER,
        expiresIn,
        expiresIn,
      );

      return {
        appId: AGORA_APP_ID,
        channelName,
        uid,
        token,
        expiresAt: now + expiresIn * 1000,
      };
    } catch (error) {
      if (error instanceof HttpsError) {
        throw error;
      }

      throw new HttpsError(
        "internal",
        "Could not prepare the call. Check backend configuration and connection.",
      );
    }
  },
);
