# implement-a-failed-mail-link-can-be-retried

A mailed sign-in link whose consume fails cannot be tried again from inside the page: the key is taken out of the URL before
the call and the effect that calls it runs once, so the only way back is the mail and a second click. This card gives the page
a second attempt of its own, with the key held in memory and the failure word unchanged.

The base revision and the measurement behind the requirement travel in the private assignment; this packet states the
requirement and carries the acceptance, not the address.
