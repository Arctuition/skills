# Email

- **Send only to a mailbox you can open**, on a record you created. A local stack can send real mail too, because the shared `.env` carries a mail key: check the recipient before clicking Send.
- **Open the received message.** Check the subject, sender name, reply-to, links and layout. Links should point to the environment that sent it.
- **Accepted is not delivered.** The send call succeeding means SendGrid took the message. ArcSite receives only bounce and drop events, so "no failure event" does not show that it reached the inbox.
- **Failure notices cannot be verified on test.** `sendgrid_webhook` returns early outside production, and in production it acts on `bounce` only. A dropped message, such as an address already on the suppression list, notifies nobody.
- **Templates render in the node server** (`apps/server` in arcsite_web). A template change needs that service deployed, and `arc_nodejs_service` shows its version.
- **Trace a send** in Graylog by its subject or recipient. For a Proposal, the webhook's `proposal_id` is the web Proposal's id, not the App one.
