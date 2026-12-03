// Give the service worker access to Firebase Messaging.
importScripts('https://www.gstatic.com/firebasejs/9.6.10/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/9.6.10/firebase-messaging-compat.js');

// Initialize the Firebase app in the service worker by passing in the messagingSenderId.
firebase.initializeApp({
  apiKey: "AIzaSyCsaiqZbG9pZUwK7v4UkDN7-CI6s12wfnA",
  authDomain: "myapp-1cb73.firebaseapp.com",
  databaseURL: "https://myapp-1cb73-default-rtdb.firebaseio.com",
  projectId: "myapp-1cb73",
  storageBucket: "myapp-1cb73.firebasestorage.app",
  messagingSenderId: "415769002415",
  appId: "1:415769002415:web:ebb33d036c2aaade3f2f5a"
});

// Retrieve an instance of Firebase Messaging so that it can handle background messages.
const messaging = firebase.messaging();