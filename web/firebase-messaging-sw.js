// Push is disabled in the default independent build.
// Operators who enable web push must provide their own configured worker.
// Do not copy production Firebase settings into this file.
self.addEventListener('install', () => self.skipWaiting());
