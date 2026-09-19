/* Firebase Cloud Messaging service worker */
importScripts('https://www.gstatic.com/firebasejs/10.7.0/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/10.7.0/firebase-messaging-compat.js');

firebase.initializeApp({
  apiKey: "AIzaSyA-AVys17vC2pbyctiuxp-EQKU032T4lhI",
  authDomain: "daybook-erydu.firebaseapp.com",
  projectId: "daybook-erydu",
  storageBucket: "daybook-erydu.firebasestorage.app",
  messagingSenderId: "121858009108",
  appId: "1:121858009108:web:6d10e244559465b2a91f01",
});

const messaging = firebase.messaging();

// Resolve icon based on where the SW is loaded from
const BASE = self.location.pathname.replace(/\/firebase-messaging-sw\.js.*$/, '');

messaging.onBackgroundMessage((payload) => {
  console.log('[sw] Background message', payload);
  const notificationTitle = payload.notification?.title || 'Daybook';
  const notificationOptions = {
    body: payload.notification?.body || '',
    icon: BASE + '/icons/Icon-192.png',
    badge: BASE + '/icons/Icon-192.png',
    data: payload.data || {},
  };
  self.registration.showNotification(notificationTitle, notificationOptions);
});

self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  const url = event.notification.data?.clickUrl || (BASE + '/#/learn');
  event.waitUntil(
    clients.matchAll({ type: 'window', includeUncontrolled: true }).then((clientList) => {
      for (const client of clientList) {
        if (client.url.includes(BASE) && 'focus' in client) return client.focus();
      }
      if (clients.openWindow) return clients.openWindow(url);
    })
  );
});
