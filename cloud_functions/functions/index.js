/**
 * ============================================================================
 * FILE: cloud_functions/functions/index.js
 * PURPOSE: OPTIONAL server-side companion to the Flutter app. Deploying
 *          this gives you TWO things the app's client code cannot do by
 *          itself (Flutter/client apps are not allowed to call the FCM
 *          "send" API directly, for security reasons):
 *
 *          1. sendBroadcastPush - triggers automatically whenever an
 *             Admin/Health Officer sends a custom broadcast message from
 *             the app (see broadcast_service.dart) and actually pushes it
 *             via FCM to the right topic, so it arrives even if a
 *             parent's phone is locked/app closed.
 *
 *          2. sendDailyVaccineReminders - a SCHEDULED job (runs once a
 *             day) that checks every child's upcoming doses and sends a
 *             push exactly 7 days before the due date, between 6-9 AM
 *             Nepal time - this is the piece that genuinely cannot be
 *             done from the Flutter app alone, since a phone app can't
 *             run code while fully closed.
 *
 * NOT DEPLOYED BY DEFAULT - this is reference code you deploy yourself.
 * Requires the Firebase "Blaze" (pay-as-you-go) plan - still free at this
 * app's scale, Blaze is just required to let Cloud Functions make
 * outbound network calls at all. See the "Push Notifications" section of
 * FIREBASE_SETUP_GUIDE.md for exact deploy steps.
 * ============================================================================
 */

const { initializeApp } = require("firebase-admin/app");
const { getFirestore } = require("firebase-admin/firestore");
const { getMessaging } = require("firebase-admin/messaging");
const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const { onSchedule } = require("firebase-functions/v2/scheduler");

initializeApp();
const db = getFirestore();
const messaging = getMessaging();

// ----------------------------------------------------------------------------
// 1. Broadcast messages (custom notes from Admin/Health Officer) -> real push
// ----------------------------------------------------------------------------
exports.sendBroadcastPush = onDocumentCreated("broadcasts/{broadcastId}", async (event) => {
  const data = event.data.data();
  if (!data) return;

  const topic = data.target === "healthPostParents" && data.healthPostId
    ? `healthpost_${data.healthPostId}`
    : "role_parent";

  await messaging.send({
    topic,
    notification: {
      title: data.title,
      body: data.body,
    },
  });

  console.log(`Broadcast "${data.title}" sent to topic "${topic}"`);
});

// ----------------------------------------------------------------------------
// 2. Daily scheduled reminder - 7 days before each dose is due, 6-9 AM NPT
// ----------------------------------------------------------------------------
exports.sendDailyVaccineReminders = onSchedule(
  {
    schedule: "0 7 * * *", // 7:00 AM every day (within the requested 6-9AM window)
    timeZone: "Asia/Kathmandu",
  },
  async () => {
    await sendReminderForOffset(7, "खोपको मिति नजिकै छ", (name) => `${name} लाई ७ दिनमा खोप लगाउनुपर्नेछ।`);
  }
);

// ----------------------------------------------------------------------------
// 2b. 3-days-before reminder, once a day at 8 AM NPT
// ----------------------------------------------------------------------------
exports.sendThreeDayVaccineReminders = onSchedule(
  {
    schedule: "0 8 * * *",
    timeZone: "Asia/Kathmandu",
  },
  async () => {
    await sendReminderForOffset(3, "खोपको मिति नजिकिँदैछ", (name) => `${name} लाई ३ दिनमा खोप लगाउनुपर्नेछ।`);
  }
);

// ----------------------------------------------------------------------------
// 2c. SAME-DAY reminders - fires 4 times (6am, 8am, 9am, 2pm NPT) on the
//     exact day a dose is due, each one asking the parent to confirm
//     whether they actually took the child to the health post yet. Tapping
//     the notification opens the app, where the parent taps the existing
//     "हो, खोप लगाइयो" button (Notifications tab) - that already calls
//     markDoseTaken() and updates Firestore, no extra code needed there.
// ----------------------------------------------------------------------------
exports.sendSameDayVaccineReminder6am = onSchedule(
  { schedule: "0 6 * * *", timeZone: "Asia/Kathmandu" },
  async () => { await sendSameDayReminder(); }
);
exports.sendSameDayVaccineReminder8am = onSchedule(
  { schedule: "0 8 * * *", timeZone: "Asia/Kathmandu" },
  async () => { await sendSameDayReminder(); }
);
exports.sendSameDayVaccineReminder9am = onSchedule(
  { schedule: "0 9 * * *", timeZone: "Asia/Kathmandu" },
  async () => { await sendSameDayReminder(); }
);
exports.sendSameDayVaccineReminder2pm = onSchedule(
  { schedule: "0 14 * * *", timeZone: "Asia/Kathmandu" },
  async () => { await sendSameDayReminder(); }
);

/**
 * Shared helper: finds every not-yet-taken dose whose scheduledDate is
 * exactly `daysBefore` days from today, and pushes a reminder to that
 * child's parent (if their FCM token is known).
 */
async function sendReminderForOffset(daysBefore, title, bodyFor) {
  const today = new Date();
  const targetDate = new Date(today);
  targetDate.setDate(today.getDate() + daysBefore);
  const targetDateStr = targetDate.toISOString().split("T")[0];

  const childrenSnapshot = await db.collection("children").get();
  let sentCount = 0;

  for (const childDoc of childrenSnapshot.docs) {
    const child = childDoc.data();
    const dosesSnapshot = await childDoc.ref.collection("doses").get();

    for (const doseDoc of dosesSnapshot.docs) {
      const dose = doseDoc.data();
      if (dose.takenDate) continue;

      const scheduledDateStr = new Date(dose.scheduledDate).toISOString().split("T")[0];
      if (scheduledDateStr !== targetDateStr) continue;

      if (!child.parentId) continue;
      const parentDoc = await db.collection("users").doc(child.parentId).get();
      const token = parentDoc.data()?.fcmToken;
      if (!token) continue;

      await messaging.send({
        token,
        notification: { title, body: bodyFor(child.name) },
      });
      sentCount++;
    }
  }

  console.log(`Sent ${sentCount} reminder(s) for ${daysBefore} day(s)-before.`);
}

/** Same-day reminder: dose is due TODAY and not yet marked taken. */
async function sendSameDayReminder() {
  const todayStr = new Date().toISOString().split("T")[0];
  const childrenSnapshot = await db.collection("children").get();
  let sentCount = 0;

  for (const childDoc of childrenSnapshot.docs) {
    const child = childDoc.data();
    const dosesSnapshot = await childDoc.ref.collection("doses").get();

    for (const doseDoc of dosesSnapshot.docs) {
      const dose = doseDoc.data();
      if (dose.takenDate) continue; // already confirmed - stop nagging

      const scheduledDateStr = new Date(dose.scheduledDate).toISOString().split("T")[0];
      if (scheduledDateStr !== todayStr) continue;

      if (!child.parentId) continue;
      const parentDoc = await db.collection("users").doc(child.parentId).get();
      const token = parentDoc.data()?.fcmToken;
      if (!token) continue;

      await messaging.send({
        token,
        notification: {
          title: "आज तपाईंको बच्चाको खोप लगाउने दिन हो",
          body: `के तपाईं ${child.name} लाई आज खोप केन्द्र लानुभयो? यहाँ थिच्नुहोस् र पुष्टि गर्नुहोस्।`,
        },
      });
      sentCount++;
    }
  }

  console.log(`Sent ${sentCount} same-day reminder(s).`);
}
