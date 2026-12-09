# Firebase setup — FOOTBALL LEGENDS 27

This repository now includes a Godot 4 Firebase Authentication service template:
- `scripts/firebase_config.gd`
- `scripts/firebase_auth.gd`

**The service is not live until you configure your own Firebase project.** No account has been created and no credentials were supplied to this repository.

## 1. Create the Firebase project
1. Open https://console.firebase.google.com/ and create a project.
2. In Project settings, add a Web app to obtain the Web API key.
3. In Authentication → Sign-in method, enable Email/Password.
4. In Realtime Database, create a database and copy its database URL.

## 2. Configure Godot
Edit `scripts/firebase_config.gd`:
- Replace `PASTE_FIREBASE_WEB_API_KEY_HERE` with the Web API key.
- Replace `PASTE_REALTIME_DATABASE_URL_HERE` with the exact Realtime Database URL.

The Web API key identifies the Firebase project; protect user data with database security rules. Never put a Firebase service-account key or admin credential in a game client.

## 3. Set Realtime Database rules
In Realtime Database → Rules, use this starter rule so each signed-in user can read/write only their own profile:

```json
{
  "rules": {
    "users": {
      "$uid": {
        ".read": "auth != null && auth.uid == $uid",
        ".write": "auth != null && auth.uid == $uid"
      }
    }
  }
}
```

Publish the rules. For a public release, add stricter validation for allowed fields and coin changes; never let the client grant itself unlimited currency.

## 4. Authentication service
The script supports email registration and email/password login through Firebase Auth REST endpoints. On registration it creates a profile with:
- a generated Player ID in the form `FL27-XXXXXXXX`
- 50 starting COINS
- an empty player list

It also exposes `save_profile(profile)` for authenticated profile updates. The UI is not yet wired into the main menu, and profile loading, token refresh, password reset, and secure server-side economy validation still need implementation.

## Important
- Use a unique email address and a strong password.
- Never share your password, verification codes, refresh token, or ID token in chat.
- Firebase free-tier quotas and current pricing depend on Google Firebase plan and usage.
- Test authentication and security rules before using real player accounts.
