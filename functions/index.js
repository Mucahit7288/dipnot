const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { logger } = require('firebase-functions');
const admin = require('firebase-admin');

admin.initializeApp();

/**
 * Permanently deletes all Firestore data under `users/{uid}` (including nested
 * `tasks/{taskId}/completions` subcollections) and removes the Firebase Auth user.
 *
 * Per PRD v1.4 §8.2: deployed in `europe-west3` on Blaze plan with a budget alert.
 */
exports.deleteAccount = onCall(
  {
    region: 'europe-west3',
    enforceAppCheck: false,
  },
  async (request) => {
    if (!request.auth) {
      throw new HttpsError(
        'unauthenticated',
        'Hesap silme işlemi için aktif kimlik doğrulaması gerekir.'
      );
    }

    const uid = request.auth.uid;
    const db = admin.firestore();
    const userDocRef = db.collection('users').doc(uid);

    logger.info('Starting permanent account deletion', { uid });

    await db.recursiveDelete(userDocRef);
    await admin.auth().deleteUser(uid);

    logger.info('Completed permanent account deletion', { uid });
    return { deleted: true, uid };
  }
);
