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
- Long-press a message to see quick reactions, the selected message,
  and its supported actions. The plus button opens the existing emoji picker.
- Reactions continue to use Unicode values over the existing chat protocol.
  Your own reaction is highlighted; tapping a reaction badge reopens the menu.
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

## Existing Erydu emoji collection

The reaction strip and badges use the original Erydu face, hand and heart sheets
created earlier. The picker keeps its existing choices and uses image assets from
the same Erydu collection. All six quick reactions use original Erydu artwork.
The original context-menu definitions (including labels, order, conditions and
callbacks) are preserved; WhatsApp is a reference for presentation only.
