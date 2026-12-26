Hi Team,

Thanks for the questions. Short answers first, with detail below each.

**1. How do you make sure one of our users can never see another user's data?**

The server decides whose data to return based only on who is signed in. Our API never accepts a user or game ID, so there is nothing to change in a request to reach someone else's game. Sessions expire after 30 minutes.

The one shared area is the leaderboard, which shows nickname and score. Players are visible by default and can opt out at sign-up or later in Settings.

**2. What happens if someone floods your API with requests?**

Excess requests are rejected before they reach the game. Today's limits are 120 API requests and 20 sign-in or registration attempts per minute per IP address, plus 5 sign-in attempts per minute per email.

These limits do not stop a large distributed attack. Before launch we would add DDoS protection at the network edge with your infrastructure team, and share the limits across all servers. We would also tune them, because many mobile customers can share one IP address.

For 50,000 users, our planning assumption is about 5,000 active and 500 simultaneous. We have not load-tested this yet. We will do so before go-live, with headroom for peaks.

**3. Where are credentials and secrets stored, and who can access them?**

Passwords are stored only as bcrypt hashes, so nobody, including us, can read them. We also store email, nickname, language, and game progress and score.

The application's signing secrets are kept out of the source code and supplied when the system is deployed. In production we propose using your approved secrets manager, with access limited to the application itself and authorized DevOps engineers, and logged.

**4. What security gaps remain, and when would you close them?**

| Gap | When |
| --- | --- |
| Enforce HTTPS everywhere | Before launch |
| DDoS protection and shared rate limits | Before launch |
| Load test and monitoring alerts | Before launch |
| Replace default database password | Before launch |
| Signing out does not immediately cancel a copied session token (valid up to 30 minutes) | [In progress] |
| No email verification or password reset | [To discuss], or removed by single sign-on |

The largest item is connecting to your existing Acme Bank login. It would remove the need for separate game passwords, and we would like to design it with your security team.

Could we schedule 30 minutes with your security and infrastructure contacts to agree on dates?

Best regards,

Marco Amato
Solution Engineer  
