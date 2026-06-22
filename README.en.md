# ExLineDemo

**🌐 語言 / Language:** [中文](README.md) | English

A demo Phoenix app that wires up the LINE SDK
[`ex_line`](https://hex.pm/packages/ex_line) end to end — **webhook receiving** plus
**sending every kind of message** — so it can run against a real LINE Official Account.

- Pulled in as a Hex package: `{:ex_line, "~> 0.1.0"}`
  ([hex.pm](https://hex.pm/packages/ex_line) · [docs](https://ex-line.hexdocs.pm)).
- Credentials can live in `config/dev.secret.exs` (gitignored), or be provided via the
  `LINE_CHANNEL_ACCESS_TOKEN` / `LINE_CHANNEL_SECRET` environment variables.

## Screenshot

Sending `help` replies with a tappable Flex command menu — tap a button to try each
message type:

<img src="demo_screenshot.png" alt="ExLineDemo command menu screenshot" width="360">

## How it is wired

| Part | Location | Notes |
| --- | --- | --- |
| Keep raw body | `lib/ex_line_demo_web/endpoint.ex` | `Plug.Parsers` gets `body_reader: {ExLine.Webhook.BodyReader, :read_body, []}` so signature verification sees the original body |
| Signature pipeline | `lib/ex_line_demo_web/router.ex` | The `:line_webhook` pipeline uses `ExLine.Webhook.Plug`; the secret is resolved per request via `&ExLineDemo.line_secret/1` |
| Webhook route | `lib/ex_line_demo_web/router.ex` | `POST /webhook/line` |
| Controller | `lib/ex_line_demo_web/controllers/webhook_controller.ex` | Replies 200 first, then processes each event in a supervised async task (failure isolation) |
| Task.Supervisor | `lib/ex_line_demo/application.ex` | Starts `{Task.Supervisor, name: ExLineDemo.TaskSup}` |
| Event router | `lib/ex_line_demo/line_router.ex` | `use ExLine.EventRouter`, text command → action |
| Event handler | `lib/ex_line_demo/line_handler.ex` | `use ExLine.EventHandler`, builds messages and replies with the `reply_token` |
| Credential lookup | `lib/ex_line_demo.ex` | `line_client/0`, `line_secret/1`; prefers config, falls back to env vars |

## Quick start

### 1. Configure credentials

Get the access token and channel secret from the Messaging API channel in the
[LINE Developers Console](https://developers.line.biz/), then pick one approach:

**Option A: `config/dev.secret.exs` (recommended for local dev)**

```bash
cp config/dev.secret.exs.example config/dev.secret.exs
# Edit config/dev.secret.exs and fill in your credentials (this file is gitignored)
```

**Option B: environment variables**

```bash
export LINE_CHANNEL_ACCESS_TOKEN="your channel access token"
export LINE_CHANNEL_SECRET="your channel secret"
```

> Lookup order: application config (`config/dev.secret.exs`) first, then env vars.

### 2. Start the server

```bash
mix deps.get        # first time only
mix phx.server      # listens on http://localhost:4000
```

### 3. Open a tunnel with ngrok

LINE needs a public HTTPS webhook URL:

```bash
ngrok http 4000
```

Copy the `https://xxxx.ngrok-free.app` that ngrok prints.

### 4. Set the webhook URL

Back in the LINE Developers Console → your Messaging API channel:

- Webhook URL: `https://xxxx.ngrok-free.app/webhook/line`
- Click "Verify" — it should succeed (an empty `events` request is sent)
- Turn on "Use webhook"
- Turn off "Auto-reply messages" / "Greeting messages" to avoid interference (optional)

### 5. Add as a friend and test

Scan the channel's QR code to add the test Official Account as a friend. On follow you
receive a **tappable Flex command menu** — tap the buttons to try each command, or send
the text commands below manually.

## Available commands

Send a text to the Official Account, or tap a button in the Flex menu (the button sends
the matching command for you):

| Command | Replies with |
| --- | --- |
| `text` | A plain text message |
| `textv2` | A textV2 message |
| `sticker` | A sticker (packageId `446` / stickerId `1988`) |
| `image` | An image message |
| `video` | A video message (**placeholder URL, see notes**) |
| `audio` | An audio message (**placeholder URL, see notes**) |
| `location` | A location message |
| `imagemap` | An imagemap (tapping the left / right half triggers a message / uri action) |
| `buttons` | Buttons template (message / postback / uri action) |
| `confirm` | Confirm template |
| `carousel` | Carousel template |
| `imagecarousel` | Image carousel template |
| `flex` | Flex bubble (header / hero / body / footer with box/text/image/button/separator) |
| `quickreply` | Text + quick reply (message / postback / camera / location) |
| `coupon` | A coupon message (**needs a real couponId first, see notes**) |
| `actions` | Showcases the action builders (datetimepicker / camera / cameraRoll / clipboard / richmenu switch) |
| `sender` | Text + a custom sender name and icon |
| `profile` | Calls `ExLine.Api.Profile.get/2`, returns your displayName |
| `bot` | Calls `ExLine.Api.Bot.info/1`, returns bot info |
| `quota` | Calls `ExLine.Api.Messaging.quota/1`, returns the message quota |
| `consumption` | Calls `quota_consumption/1`, returns this month's used message count |
| `sent` | Calls `sent_count/3`, returns yesterday's push delivery count |
| `followers` | Calls `ExLine.Api.Profile.followers/2`, returns the follower count on this page |
| `endpoint` | Calls `ExLine.Api.Webhook.get_endpoint/1` + `test_endpoint/2`, shows and tests the webhook endpoint |
| `loading` | Shows a loading animation → simulates 3s of work → returns the result via **push** (1-on-1 chats only) |
| `help` | Returns a **tappable Flex command menu** (any unmatched text returns this too) |

Other interactions:

- **Follow (add as friend)** → welcome message + Flex command menu
- Send an **image** → replies "Received an image, id=..." (from `event.message.id`)
- Tap a button in `buttons` / `quickreply` → triggers a **postback**, which echoes the `data`
- Send `help` or any unmatched text → returns the Flex command menu

## ⚠️ Notes

- **Video/audio placeholders**: the `video` and `audio` commands use placeholder URLs
  (`https://example.com/demo/sample.mp4`, `.m4a`, defined as `@demo_video_url` /
  `@demo_audio_url` in `lib/ex_line_demo/line_handler.ex`). LINE actually fetches the
  media, so **replace them with your own publicly accessible HTTPS URLs** to see them.
- **`coupon` needs a real couponId**: a coupon message must reference a coupon created in
  the LINE Official Account Manager (the SDK has no coupon-management API yet). The
  `@coupon_id` in `lib/ex_line_demo/line_handler.ex` defaults to an empty string; while
  **unset**, sending `coupon` replies with instructions, and only once filled does it send
  an actual coupon.
- **Media must be HTTPS and publicly accessible**: image uses `https://picsum.photos/1024`,
  and imagemap uses `https://picsum.photos` as the base URL (LINE requests
  `base_url/{width}`).
- **`actions` command**: it puts datetimepicker / camera / cameraRoll / clipboard /
  richmenu switch into a single buttons template, mainly to showcase the builders. Note
  LINE's placement constraints (e.g. the max action count in a buttons template, and that
  richmenu switch only works inside a rich menu) — this message may get a 4xx from LINE,
  which is expected.

## Verification

```bash
mix compile   # should have no errors and no warnings
mix test      # should all pass (includes the webhook signature tests)
```
