# implement-a-failed-mail-link-can-be-retried

A mailed sign-in link whose consume fails cannot be tried again from inside the page: the key is taken out of the URL before
the call and the effect that calls it runs once, so the only way back is the mail and a second click. This card gives the page
a second attempt of its own, with the key held in memory and the failure word unchanged.

The requirement is unmet at the base named in `SPEC.md`, and the three measurements behind that sentence are quoted there
verbatim - including the one that says the effect runs once with empty deps and the one that says the key is removed from the
URL on purpose.
