// Error tracking, off until the image is built with VITE_SENTRY_DSN. Loaded as
// a separate chunk, so a build without a DSN ships none of the SDK.
const dsn = import.meta.env.VITE_SENTRY_DSN;

if (dsn) {
  import('@sentry/react')
    .then((Sentry) => {
      Sentry.init({
        dsn,
        environment: import.meta.env.MODE,
        release: import.meta.env.VITE_SENTRY_RELEASE || undefined,
        // People's money: no user info, cookies, headers, bodies or query
        // strings go to a third party (the SDK's defaults collect them).
        dataCollection: {
          userInfo: false,
          cookies: false,
          httpHeaders: false,
          httpBodies: [],
          urlQueryParams: false,
        },
      });
    })
    .catch(() => {
      // A blocked or failed SDK load must never break the app.
    });
}
