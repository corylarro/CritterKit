# CritterKit for iOS

An animated mascot that lives on top of your iPhone app and reacts to what's happening: it watches people type, cheers when things work, looks worried when they don't, and walks over to point at things. Works with SwiftUI and UIKit on iOS 15 or later.

## Effects on your UI (iOS 17+)

Your mascot can do things to your views: set a card on fire, polish it, stomp until it shakes, or freeze it solid. Any view marked with `.critterTarget` works, and it's always put back exactly as it was:

```swift
StreakCard().critterTarget("streak")

Critter.effect(.burn, on: "streak", from: "flame")   // .burn, .shine, .quake, .freeze
```

## What it notices on its own

With `autopilot` on (the default), Critter reacts without any extra code:

- Typing in any text field: its eyes follow the caret
- Password fields: it covers its eyes
- The keyboard: it hops on top so it stays in view
- Coming back to the app after a while: it waves, or peeks over your tab bar with its hands on the edge
- Sheets sliding up: now and then it peeks over the top of the sheet
- In-app purchases: it cheers and holds up a "Thank you!" sign (it only watches; your code still finishes the transaction)
- Pull to refresh: it thinks while the refresh runs
- Screenshots: a photo pose (paint a custom pose named `photo`), with a line like "Get my good side!"
- Losing the connection, and holding up a "Back online!" sign when it returns
- Error alerts your app shows ("Couldn't save", "Incorrect password"). Confirmations like "Delete this?" are left alone.

Want less? Pick what it reacts to:

```swift
Critter.start(.init(mascotID: "your-mascot-id", autopilot: .minimal))          // typing and the connection only
Critter.start(.init(mascotID: "your-mascot-id", autopilot: [.typing, .welcome])) // just these
Critter.start(.init(mascotID: "your-mascot-id", autopilot: false))               // nothing; you call every reaction
```

Leave it on everything and you can flip these switches on your My mascot page instead, no app update needed.

## One line each

For the moments only your app knows about, it's one line:

```swift
Critter.point(at: "email", say: "That email looks off.")      // walk over to a field marked .critterTarget("email")
Critter.celebrate(at: "streak", say: "7 days in a row!")      // cheer next to something
Critter.moment(.firstPurchase)                                // built-in moments: welcome, purchase, streak, level-up, goal…
Critter.play([["do": "flip"], ["do": "say", "text": "Level {level}!"]], values: ["level": 5])
Critter.effect(.burn, on: "streak")                           // burn, shine, quake or freeze a marked view (iOS 17+)
try await Critter.watch(success: "Saved!") { try await api.save(note) }   // thinks, then cheers or looks worried
```

### A face in your layout

The floating mascot is one option. `CritterFace` puts the mascot inside your own views: a big close-up for a header, or a head for an avatar. Its eyes follow touches, it blinks and reacts.

```swift
CritterFace(framing: .face, leansOut: true)     // header; now and then it leans out over the bottom edge, hands on it
    .frame(height: 280)

CritterFace(framing: .head)                     // avatar, for an assistant chat or a profile
    .frame(width: 44, height: 44)
    .clipShape(Circle())

@StateObject var face = CritterFaceController()
CritterFace(framing: .head, controller: face)
face.react(.thinking); face.say("Let me check…")
```

### Ready-made screens

Six screens with the mascot already wired in. Pass your own text and colors, or copy the source and change anything:

```swift
CritterGreetingHeader(title: "Ready for a quiet ten minutes?", chips: ["6 day streak"], buttonTitle: "Start session") { start() }
CritterEmptyState(title: "Nothing on your list yet", message: "Add one small thing.", buttonTitle: "Add your first task") { add() }
CritterSuccessScreen(title: "Workout complete", message: "Four this week.", stats: [("32", "minutes"), ("4", "this week")]) { dismiss() }
CritterAssistantChat(name: "Pip", subtitle: "Your budget buddy", messages: messages, isThinking: waiting) { send($0) }
CritterLoadingScreen(title: "Building your plan", tips: ["Looking at your spending…"], progress: progress, isDone: done)
CritterErrorScreen(title: "Lost the connection", message: "Your changes are saved on this phone.") { await sync() }
```

`CritterFace(framing: .body)` puts the whole mascot in any view, standing, sized to fit. For long lists (chat rows, comments), `CritterAvatarImage()` is a still picture of its head that costs almost nothing to show.

### The pose pack

Every new mascot gets nine extra poses painted for free. The cheer, the shrug and covering its eyes on password fields happen on their own. These are one line each:

```swift
Critter.sign("Saved!")                                        // holds up a sign with your text on it
Critter.thumbsUp(say: "Looks good.")
Critter.sit(on: "planCard", say: "Comfy.")                    // sits on the top edge, legs hanging over
Critter.pointDown(at: "upgrade", say: "This one!")            // stands above it and points down
Critter.peek(from: "tipCard", cornerRadius: 18)               // hands on the top edge, peeking over it
Critter.peek(from: "tipCard", side: .right, say: "Psst.")     // leans out from behind its side
```

## Moments from your dashboard

Moments you set up on your mascot's page at critterkit.com ("when someone taps Upgrade, celebrate", "when someone visits /thank-you, say thanks") run in your app too, with no app update:

```swift
Button("Upgrade") { showPaywall() }
    .critterTarget("upgrade")          // taps on it count as tapping "upgrade"

ThankYouView()
    .critterScreen("thank-you")        // showing it counts as visiting /thank-you

Critter.tapped("Upgrade")              // or report a tap yourself, from anywhere
```

"Point at" moments walk to the `.critterTarget` with that name. The "words appear on the page" trigger is web only.


Make your mascot at [critterkit.com](https://www.critterkit.com), then copy its id.

## Install

In Xcode: **File → Add Package Dependencies…**, paste

```
https://github.com/corylarro/CritterKit
```

and add `CritterKit` to your app target.

## Use it

```swift
import CritterKit

// SwiftUI: on your root view
ContentView().critterMascot(.init(mascotID: "your-mascot-id"))

// UIKit: once your window is showing
Critter.start(.init(mascotID: "your-mascot-id"))
```

Name views so the mascot can walk to them, then point or celebrate:

```swift
TextField("Email", text: $email).critterTarget("email")

Critter.point(at: "email", say: "That email looks off.")
Critter.celebrate(at: "streak", say: "7 days in a row!")

// UIKit views work directly
Critter.point(at: emailField, say: "That email looks off.")
```

React to network calls (thinks while waiting, then cheers or looks worried):

```swift
try await Critter.watch(success: "Saved!") {
    try await api.save(note)
}
```

Celebrate the moments only your app knows about:

```swift
Critter.moment(.firstPurchase)
Critter.moment(.streak(days: 7))
Critter.moment(.levelUp(5))
```

Play a custom moment (build one at [critterkit.com/studio](https://www.critterkit.com/studio)), including custom poses you painted for your mascot:

```swift
Critter.play([["do": "pose", "name": "snowboarding"], ["do": "spin"], ["do": "say", "text": "Level {level}!"]],
             values: ["level": level])
```

Walk people through a screen:

```swift
Critter.tour([("plan", "Pick a plan"), ("start", "Then tap here")], done: "You're all set!")
```

Other calls: `Critter.react(.love)`, `Critter.say("Hi!")`, `Critter.set(.thinking)`, `Critter.home()`, `Critter.hide()`, `Critter.show()`, `Critter.stop()`, `Critter.season(.snow)`.

Options for `Critter.Configuration`: `mascotID`, `corner` (`.bottomRight`, `.bottomLeft`, `.topRight`, `.topLeft`), `offset`, `size`, `greets`, `greeting`, `autopilot`, `hideable`, `sleepAfter`, `seasonal`.

Events:

```swift
Critter.onEvent = { event in print(event) }   // .ready, .tapped, .hidden, .shown, .failedToLoad, .stateChanged
```

The mascot is drawn by the Critterkit engine, which loads from critterkit.com, so your app needs a network connection the first time it shows the mascot.

Full docs: [critterkit.com/docs](https://www.critterkit.com/docs#ios)

Critterkit is a product of Zero to Build LLC.
