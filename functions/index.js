const { initializeApp } = require("firebase-admin/app");
initializeApp();

module.exports = {
  ...require("./src/video"),
  ...require("./src/notifications"),
  ...require("./src/visit-assistant"),
};
