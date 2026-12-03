const functions = require("firebase-functions");
const admin = require("firebase-admin");
const express = require("express");
const bodyParser = require("body-parser");
const cors = require("cors");

// En Cloud Functions las credenciales del proyecto se toman automáticamente,
// así que no hace falta (ni se debe subir) un service-account-key.json.
admin.initializeApp();

const app = express();
app.use(cors({ origin: true }));
app.use(bodyParser.json());

// Logging
app.use((req, res, next) => {
  functions.logger.info(`[${new Date().toISOString()}] ${req.method} ${req.path}`);
  next();
});

// Notificación en background
const sendBackgroundNotification = async ({ tokens, title, body, data }) => {
  const androidConfig = {
    priority: "high",
    ttl: 3600,
    notification: {
      channelId: "new_report",
      sound: "default",
      visibility: "public",
      defaultSound: true,
      defaultVibrateTimings: true,
      defaultLightSettings: true,
      clickAction: "FLUTTER_NOTIFICATION_CLICK",
    },
  };

  const apnsConfig = {
    payload: {
      aps: {
        alert: { title, body },
        sound: "default",
        "content-available": 1,
        "mutable-content": 1,
      },
    },
  };

  const message = {
    notification: { title, body },
    data: {
      ...data,
      click_action: "FLUTTER_NOTIFICATION_CLICK",
      priority: "high",
      sound: "default",
    },
    android: androidConfig,
    apns: apnsConfig,
    tokens,
  };

  try {
    const response = await admin.messaging().sendEachForMulticast(message);
    return response;
  } catch (error) {
    functions.logger.error("Error sending notification:", error);
    throw error;
  }
};

// Limpieza de tokens inválidos
async function cleanupInvalidTokens(responses, tokens, techniciansSnapshot) {
  const db = admin.firestore();
  const batch = db.batch();
  let count = 0;

  responses.forEach((res, idx) => {
    if (!res.success && isTokenInvalid(res.error)) {
      const invalidToken = tokens[idx];
      techniciansSnapshot.forEach(doc => {
        if (doc.data().deviceToken === invalidToken) {
          batch.update(doc.ref, {
            deviceToken: admin.firestore.FieldValue.delete(),
            notificationStatus: "token_invalid",
            lastTokenUpdate: admin.firestore.FieldValue.serverTimestamp(),
          });
          count++;
        }
      });
    }
  });

  if (count > 0) {
    await batch.commit();
    functions.logger.info(`Cleaned ${count} invalid tokens`);
  }
}

function isTokenInvalid(error) {
  return error && [
    "messaging/registration-token-not-registered",
    "messaging/invalid-registration-token",
  ].includes(error.code);
}

// Arma el texto de la notificación a partir de los datos del reporte, para
// que el técnico vea de un vistazo qué máquina es y si está detenida.
// Se hace aquí (y no solo en la app) para que el texto sea el mismo aunque
// el reportero tenga una versión vieja de la app.
function buildReportNotification({ machine, isMachineStopped, reportType }) {
  const machineName = String(machine ?? "").trim() || "Máquina sin nombre";
  const critical = String(isMachineStopped) === "true";
  const failure = String(reportType ?? "").trim();

  const title = critical
    ? `🔴 CRÍTICO: ${machineName} detenida`
    : `Nuevo reporte: ${machineName}`;

  const status = critical ? "Máquina detenida" : "No crítico";
  const body = failure
    ? `${failure} · ${status}. Toca para ver el reporte.`
    : `${status}. Toca para ver el reporte.`;

  return { title, body };
}

// Enviar notificación de reporte
app.post("/send-report-notification", async (req, res) => {
  const { reportId, reportType, machine, isMachineStopped } = req.body;
  const { title, body } = buildReportNotification({ machine, isMachineStopped, reportType });

  try {
    const db = admin.firestore();
    // Solo filtramos por rol en la consulta: los técnicos creados a mano
    // pueden no tener el campo isActive, y la app los trata como activos.
    const snapshot = await db.collection("users")
      .where("role", "==", "technician")
      .get();

    const activeTechnicians = snapshot.docs
      .filter(doc => doc.data().isActive !== false);

    const tokens = [...new Set(activeTechnicians
      .map(doc => doc.data().deviceToken)
      .filter(token => typeof token === "string" && token.length > 0))];

    functions.logger.info(
      `Technicians: ${snapshot.size}, active: ${activeTechnicians.length}, ` +
      `tokens: ${tokens.length}`,
    );

    if (tokens.length === 0) {
      return res.status(200).json({
        success: true,
        message: "No active technicians with a device token",
        successCount: 0,
        failureCount: 0,
        totalTokens: 0,
      });
    }

    const notificationData = {
      // FCM solo acepta strings en data
      reportId: String(reportId ?? ""),
      reportType: String(reportType ?? ""),
      machine: String(machine ?? ""),
      isMachineStopped: String(isMachineStopped ?? "false"),
      notificationType: "new_report",
      timestamp: new Date().toISOString(),
      _notificationTitle: title,
      _notificationBody: body,
      _notificationAndroidChannelId: "new_report",
      _notificationSound: "default",
    };

    const response = await sendBackgroundNotification({
      tokens,
      title,
      body,
      data: notificationData,
    });

    if (response.failureCount > 0) {
      response.responses.forEach((r, i) => {
        if (!r.success) {
          functions.logger.warn(`Token ${i} failed: ${r.error && r.error.code}`);
        }
      });
      await cleanupInvalidTokens(response.responses, tokens, snapshot);
    }


    res.status(200).json({
      success: true,
      successCount: response.successCount,
      failureCount: response.failureCount,
      totalTokens: tokens.length,
    });

  } catch (error) {
    functions.logger.error("Notification error:", error);
    res.status(500).json({ success: false, error: error.message });
  }
});

// Endpoint de prueba
app.post("/test-notification", async (req, res) => {
  const { deviceToken } = req.body;

  if (!deviceToken) {
    return res.status(400).json({ success: false, error: "deviceToken required" });
  }

  try {
    const response = await sendBackgroundNotification({
      tokens: [deviceToken],
      title: "🧪 Test Notification",
      body: "Testing notification delivery",
      data: { test: "true", timestamp: new Date().toISOString() },
    });

    res.status(200).json({
      success: true,
      successCount: response.successCount,
      failureCount: response.failureCount,
    });
  } catch (error) {
    res.status(500).json({ success: false, error: error.message });
  }
});

// Endpoint de verificación
app.get("/health", (req, res) => {
  res.status(200).json({
    status: "healthy",
    service: "Notification Service",
    version: "1.0.0",
    timestamp: new Date().toISOString(),
  });
});

// Exportar como Cloud Function
exports.api = functions.https.onRequest(app);
