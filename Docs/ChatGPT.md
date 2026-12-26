# ChatGPT program chat

People sign in with their own ChatGPT account and their plan pays for the requests ("Sign in with ChatGPT", plan usage).
No API key, no server. Code: `Overload/Services/ChatGPT`, `Overload/Features/Coach`.

- Docs: https://developers.openai.com/siwc/token-sharing-open-source
- Flow: `dynamic_agent_client` registration, PKCE, system browser, redirect to a listener on 127.0.0.1 inside the app that runs only during the sign-in. ID token is checked against OpenAI's keys. Tokens are in the keychain (this device only).
- Requests: `POST /v1/responses`, `store: false`, streamed; the answer is JSON (`CoachReply`). Only exercises the app knows are accepted.
- Sent: messages, exercise names and favorites; last sets per exercise only if switched on. Never: body weight, photos.
- Needs ChatGPT Plus or Pro according to the developer docs.

## App Store

On since 1.1 (`CoachFeature.isAvailable`). OpenAI's docs describe the self-serve path for open-source and locally hosted apps; paid or remotely hosted apps need https://openai.com/form/sign-in-with-chatgpt-interest/. Overload is free, has no server and its source is public. The docs do not mention App Store distribution.
The button has no ChatGPT logo; the logo needs OpenAI's brand permission.

OpenAI's DevKit is under a noncommercial licence; none of its code is used here.
