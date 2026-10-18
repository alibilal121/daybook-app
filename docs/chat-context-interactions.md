# Chat context interactions

## Reference observations

The supplied WhatsApp screenshots show:
- A dimmed chat list behind a floating conversation preview.
- A rounded preview header and a separate rounded action menu beneath it.
- Leading outline action icons, readable labels, and red destructive actions.
- Sent and received messages on opposite sides with timestamps and read checks.
- Arabic message content within the conversation.

Neither supplied screenshot shows an open reaction picker. The reaction overlay
therefore follows the same floating, rounded treatment rather than copying an
unseen picker.

## Flutter behavior

- Chat rows use a circular avatar, name, last message, localized time/date,
  delivery checks, and trailing unread, mute, pin, and favorite indicators.
- Long-press a row to peek. Tap the preview header to open that conversation.
- Peeking reads cached messages first, then requests up to eight messages when
  needed. It does not open a thread, mark it read, emit typing, or change drafts.
  Logout, account changes, and provider disposal invalidate pending peek results.
- Existing pin, favorite, mute, read/unread, archive, clear, block, and
  delete/leave actions retain their callbacks and destructive confirmations.
  Mute duration choices (8 hours, one week, always) are available here.
- Long-press a message to see quick reactions, the selected message,
  and its supported actions. The plus button opens the existing emoji picker.
- Reactions continue to use Unicode values over the existing chat protocol.
  Your own reaction is highlighted; tapping a reaction badge toggles that value.
- Menus scroll independently on short screens and support Arabic direction,
  large text, dark/light themes, outside-tap dismissal, and back navigation.
- Obscene hand gestures and devil faces are omitted from the supplied picker.

## Verification

Focused widget tests cover reaction selection, the plus picker, dismissal,
the original menu options and order, conversation peeking, opening a preview, archive
callbacks, and small Arabic layouts with large text. Provider tests cover read-only
preview behavior, cached previews, and logout/account-switch races.

Run `flutter analyze`, `flutter test`, and
`flutter build ios --simulator --debug` on the Mac.

## Message interaction reference

The focused interaction was independently implemented using Flutter SDK widgets,
with behavior referenced from flutter_chat_reactions version 1.0.0:
https://pub.dev/packages/flutter_chat_reactions/versions/1.0.0
The package is not a dependency, and no package implementation is vendored.

The actual message bubble is lifted above a blurred, dimmed background, with an
animated quick-reaction row above it and the original action menu below it.
Controls stay inside safe areas and above the keyboard. Long messages scroll;
large text (2x or more) and short viewports use a compact bottom presentation.
Long press, secondary click, Enter, and the context-menu keyboard shortcut open
the menu. Back, Escape, outside taps, and removing the message dismiss it.
The blur appears on the first overlay frame; only the controls animate.
Reduced-motion preferences disable entry animation. The plus button opens the
existing picker after the focused overlay closes.

Reaction rows, badges, and the picker render the original native Unicode emoji
through EryduEmoji. Custom sprite artwork is no longer used. Existing Unicode
reaction values and backend callbacks are preserved. Message selection is available beside other message actions. Chat headers keep
search and open contact/group details when the profile is tapped. The unused
export action and header overflow button have been removed from direct and group
chats. Group administrators can rename groups and manage members from group
details. Mute/favorite/clear/block/delete/leave remain in the conversation list
menu, while reporting remains in contact info.
Message action labels and feedback use the selected interface language.

Replies resolve their original message from the conversation cache when the
server supplies only replyToId. Optimistic replies, sent acknowledgements, and
subsequent message loads retain the quote. An unavailable original still shows
a localized reply placeholder; deleted originals show the deletion label.

Focused tests additionally cover geometry, safe edges, keyboard insets, Arabic
physical alignment, compact fallbacks, keyboard/right-click triggers, dismissal
when a message disappears, and toggling an existing reaction badge.
