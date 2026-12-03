/**
 * Import function triggers from their respective submodules:
 *
 * const {onCall} = require("firebase-functions/v2/https");
 * const {onDocumentWritten} = require("firebase-functions/v2/firestore");
 *
 * See a full list of supported triggers at https://firebase.google.com/docs/functions
 */

const { setGlobalOptions } = require("firebase-functions");
// const {onRequest} = require("firebase-functions/https");
// const logger = require("firebase-functions/logger");

// For cost control, you can set the maximum number of containers that can be
// running at the same time. This helps mitigate the impact of unexpected
// traffic spikes by instead downgrading performance. This limit is a
// per-function limit. You can override the limit for each function using the
// `maxInstances` option in the function's options, e.g.
// `onRequest({ maxInstances: 5 }, (req, res) => { ... })`.
// NOTE: setGlobalOptions does not apply to functions using the v1 API. V1
// functions should each use functions.runWith({ maxInstances: 10 }) instead.
// In the v1 API, each function can only serve one request per container, so
// this will be the maximum concurrent request count.
setGlobalOptions({ maxInstances: 10 });

// Create and deploy your first functions
// https://firebase.google.com/docs/functions/get-started

// exports.helloWorld = onRequest((request, response) => {
//   logger.info("Hello logs!", {structuredData: true});
//   response.send("Hello from Firebase!");
// });


const { onDocumentCreated, onDocumentUpdated } = require("firebase-functions/v2/firestore");
const admin = require("firebase-admin");
admin.initializeApp();

exports.sendChatNotification = onDocumentCreated(
  "chats/{chatId}/messages/{messageId}",
  async (event) => {
    const message = event.data.data();
    const chatId = event.params.chatId;
    const uids = chatId.split("_");
    const receiverUids = uids.filter((uid) => uid !== message.senderId);

    // Collect all recipient tokens (except sender)
    const tokens = [];
    for (const uid of receiverUids) {
      const userDoc = await admin.firestore()
        .collection("users")
        .doc(uid)
        .get();
      const userData = userDoc.exists ? userDoc.data() : null;
      if (userData && userData.fcmToken) {
        tokens.push(userData.fcmToken);
      }
    }

    // Fetch sender's display name
    let senderData = { displayName: "New Message" };
    if (message.senderId) {
      const senderDoc = await admin.firestore()
        .collection("users")
        .doc(message.senderId)
        .get();
      if (senderDoc.exists) {
        senderData = senderDoc.data();
      }
    }

    if (tokens.length > 0) {
      try {
        await admin.messaging().sendMulticast({
          tokens,
          notification: {
            title: senderData.displayName || "New Message",
            body: message.type === "text" ? message.content : "File shared",
          },
          data: {
            chatId,
            type: "chat",
            senderId: message.senderId || "",
            senderName: senderData.displayName || "New Message",
            senderPhotoUrl: senderData.photoUrl || "",
          },
        });
        // Store notification in each recipient's notifications subcollection
        const notificationData = {
          title: senderData.displayName || "New Message",
          body: message.type === "text" ? message.content : "File shared",
          timestamp: admin.firestore.FieldValue.serverTimestamp(),
          read: false,
          chatId,
          type: "chat",
        };
        for (const uid of receiverUids) {
          if (uid !== message.senderId) {
            await admin.firestore()
              .collection("users")
              .doc(uid)
              .collection("notifications")
              .add(notificationData);
          }
        }
      } catch (error) {
        console.error("Error sending chat notification:", error);
      }
    }
  },
);

exports.sendGroupNotification = onDocumentCreated(
  "groups/{groupId}/messages/{messageId}",
  async (event) => {
    const message = event.data.data();
    const groupId = event.params.groupId;

    const groupDoc = await admin.firestore()
      .collection("groups")
      .doc(groupId)
      .get();
    const groupData = groupDoc.exists ? groupDoc.data() : null;
    if (!groupData) return;

    const members = groupData.members || [];
    const tokens = [];

    for (const uid of members) {
      if (uid !== message.senderId) {
        const userDoc = await admin.firestore()
          .collection("users")
          .doc(uid)
          .get();
        const userData = userDoc.exists ? userDoc.data() : null;
        if (userData && userData.fcmToken) {
          tokens.push(userData.fcmToken);
        }
      }
    }

    console.log("Group Notification: groupId:", groupId, "tokens:", tokens, "members:", members,
      "senderId:", message.senderId);

    if (tokens.length === 0) {
      console.log("No FCM tokens found for group notification. Skipping FCM send.");
    } else {
      try {
        // Always include notification block for background/terminated delivery
        await admin.messaging().sendMulticast({
          tokens,
          notification: {
            title: groupData.name || "Group Message",
            body: message.type === "text" ? message.content : "File shared",
          },
          data: {
            groupId: groupId,
            type: "group",
            groupName: groupData.name || "Group Message",
          },
        });
      } catch (error) {
        console.error("Error sending group notification (FCM):", error);
      }
    }
    // Store notification in each user's notifications subcollection and increment unread count
    const notificationData = {
      title: groupData.name || "Group Message",
      body: message.type === "text" ? message.content : "File shared",
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
      read: false,
      groupId,
      type: "group",
    };
    for (const uid of members) {
      if (uid !== message.senderId) {
        try {
          // Add notification document
          // Add notification document
          await admin.firestore()
            .collection("users")
            .doc(uid)
            .collection("notifications")
            .add(notificationData);
          // Increment unread count for this group for this user
          const unreadRef = admin.firestore()
            .collection("users")
            .doc(uid)
            .collection("group_unread")
            .doc(groupId);
          await unreadRef.set({
            unread: admin.firestore.FieldValue.increment(1),
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
          }, { merge: true });
        } catch (firestoreError) {
          console.error("Error writing notification/unread to Firestore for uid:", uid, firestoreError);
        }
      }
    }
  },
);

exports.sendUserNotification = onDocumentCreated(
  "users/{userId}/notifications/{notificationId}",
  async (event) => {
    const notification = event.data.data();
    const userId = event.params.userId;
    const notificationId = event.params.notificationId;
    const notifRef = admin.firestore().collection("users").doc(userId).collection("notifications").doc(notificationId);
    // Normalize legacy follow-request titles/bodies to remove the word "request"
    try {
      const titleLower = (notification.title || "").toString().toLowerCase();
      const bodyLower = (notification.body || "").toString().toLowerCase();
      const fromName = notification.fromDisplayName || notification.fromEmail || "Someone";
      const updates = {};

      // Legacy follow request created by older clients/flows
      if (notification.type === "follow_request"||/follow request/.test(titleLower)||/follow request/.test(bodyLower)) {
        updates.type = "follow";
        updates.title = "New Follower";
        updates.body = `You received a follow from "${fromName}".`;
      }

      // Legacy friend-accept phrasing that mentions "follow request"
      if (notification.type === "friend_accept" && /follow request/.test(titleLower + " " + bodyLower)) {
        updates.title = "Follow Accepted";
        updates.body = `${fromName} accepted your follow. You are now friends!`;
      }

      if (Object.keys(updates).length > 0) {
        await notifRef.update(updates);
        // apply updates to local object so message sent to FCM is normalized
        Object.assign(notification, updates);
      }
    } catch (normErr) {
      console.error("Error normalizing notification:", normErr);
    }
    // Fetch user's FCM token
    const userDoc = await admin.firestore().collection("users").doc(userId).get();
    const userData = userDoc.exists ? userDoc.data() : null;
    if (userData && userData.fcmToken) {
      try {
        await admin.messaging().send({
          token: userData.fcmToken,
          notification: {
            title: notification.title || "Notification",
            body: notification.body || "You have a new notification!",
          },
          data: {
            type: notification.type || "general",
            notificationId: event.params.notificationId,
          },
        });
      } catch (error) {
        console.error("Error sending user notification (FCM):", error);
      }
    }
  },
);

const { onCall } = require("firebase-functions/v2/https");
const { HttpsError } = require("firebase-functions/v2/https");


exports.deleteUser = onCall(async (data, context) => {
  if (!context.auth) {
    throw new HttpsError(
      "unauthenticated",
      "Must be authenticated to delete users",
    );
  }

  const uid = data.uid;
  if (!uid) {
    throw new HttpsError("invalid-argument", "uid is required");
  }

  console.log(
    "deleteUser called for uid:",
    uid,
    "by:",
    context.auth.uid || "unknown",
  );

  try {
    await admin.auth().deleteUser(uid);
    console.log("Successfully deleted auth user:", uid);
    return { success: true };
  } catch (error) {
    console.error("Error deleting auth user:", uid, error);
    throw new HttpsError("internal", error.message);
  }
});

const { onRequest } = require("firebase-functions/v2/https");

// HTTP fallback for environments where the callable SDK can't reach platform channel.
// Expects Authorization: Bearer <idToken> header and JSON body { uid: string }
exports.deleteUserHttp = onRequest(async (req, res) => {
  try {
    if (req.method !== "POST") {
      res.status(405).send({ error: "Method not allowed" });
      return;
    }
    const authHeader = req.get("Authorization") || "";
    if (!authHeader.startsWith("Bearer ")) {
      res.status(401).send({ error: "Unauthorized: missing bearer token" });
      return;
    }
    const idToken = authHeader.split("Bearer ")[1];
    let callerUid = null;
    try {
      const decoded = await admin.auth().verifyIdToken(idToken);
      callerUid = decoded.uid;
    } catch (verifyErr) {
      console.error("Failed to verify id token:", verifyErr);
      res.status(401).send({ error: "Unauthorized: invalid token" });
      return;
    }

    const uid = req.body && req.body.uid;
    if (!uid) {
      res.status(400).send({ error: "Missing uid in request body" });
      return;
    }

    // Optional: check caller's custom claims for admin role before deleting
    // const caller = await admin.auth().getUser(callerUid);
    // if (!caller.customClaims || !caller.customClaims.admin) {
    //   res.status(403).send({ error: "Forbidden: requires admin" });
    //   return;
    // }

    // 1. Archive user data to deleted_users before deletion
    const userDoc = await admin.firestore().collection("users").doc(uid).get();
    if (userDoc.exists) {
      const userData = userDoc.data();
      await admin.firestore().collection("deleted_users").doc(uid).set({
        ...userData,
        deletedAt: admin.firestore.FieldValue.serverTimestamp(),
        deletedBy: callerUid,
      });
      console.log("Archived user data to deleted_users:", uid);
    }

    // 2. Delete all subcollections under the user document
    const subcollections = [
      "notifications",
      "messages",
      "connections",
      "blocked_users",
      "group_unread",
      "chats",
      "drafts",
    ];

    for (const subcollection of subcollections) {
      const snapshot = await admin.firestore()
        .collection("users")
        .doc(uid)
        .collection(subcollection)
        .get();
      const batch = admin.firestore().batch();
      snapshot.docs.forEach((doc) => {
        batch.delete(doc.ref);
      });
      if (snapshot.size > 0) {
        await batch.commit();
        console.log(`Deleted ${snapshot.size} documents from ${subcollection}`);
      }
    }

    // 3. Delete the user document from Firestore
    await admin.firestore().collection("users").doc(uid).delete();
    console.log("Deleted user Firestore document:", uid);

    // 4. Delete from Firebase Auth
    await admin.auth().deleteUser(uid);
    console.log("deleteUserHttp: deleted user from Auth", uid, "requestedBy", callerUid);

    res.status(200).send({ success: true, message: "User deleted successfully" });
  } catch (error) {
    console.error("deleteUserHttp error:", error);
    res.status(500).send({ error: error.message || String(error) });
  }
});

// When admin replies to a feedback document, create a user notification.
// Use v2 onDocumentUpdated trigger and the v2 event shape (event.data.before / event.data.after).
exports.onFeedbackUpdated = onDocumentUpdated("feedback/{feedbackId}", async (event) => {
  try {
    const before = event.data && event.data.before ? event.data.before.data() : null;
    const after = event.data && event.data.after ? event.data.after.data() : null;
    if (!after) return;

    const beforeResponse = before ? (before.adminResponse || "") : "";
    const afterResponse = after.adminResponse || "";

    // If adminResponse became non-empty (new reply)
    if ((beforeResponse == null || beforeResponse === "") && afterResponse && afterResponse.length > 0) {
      const userId = after.userId || after.user || null;
      if (!userId) {
        console.log("onFeedbackUpdated: no userId found on feedback", event.params.feedbackId);
        return;
      }

      const notificationData = {
        type: "feedback_reply",
        title: "Admin Replied",
        body: `Admin replied to your feedback: ${afterResponse}`,
        feedbackId: event.params.feedbackId,
        timestamp: admin.firestore.FieldValue.serverTimestamp(),
        read: false,
      };

      await admin.firestore()
        .collection("users")
        .doc(userId)
        .collection("notifications")
        .add(notificationData);

      console.log("onFeedbackUpdated: notification written for user", userId);
    }
  } catch (err) {
    console.error("onFeedbackUpdated error:", err);
  }
});
