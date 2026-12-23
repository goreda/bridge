# implement-admin-probe-read-has-its-own-deadline

The 0345 patch wrapped two of the app's three reads in `withScopedReadDeadline` (`app.js:1409`, `:2491`). The admin probe fetch at `app.js:1358` passes only its caller's signal, so it can wait as long as that caller never aborts.
